# ============================================================================
# NotaFiscalService — Camada de emissão de NF-e com padrão ADAPTER.
#
# ENV['NFE_PROVIDER'] decide QUEM emite:
#   - "mock"  (padrão): simula a emissão localmente. Sem certificado, sem custo.
#   - "focus" (produção): chamaria a API real do Focus NFe (precisa token + A1).
#
# O mock devolve EXATAMENTE o mesmo formato do provedor real. Então todo o resto
# do sistema (guardar a chave, gerar a DANFE, anexar no e-mail) é código 100% real
# — só a chamada final é simulada. É isso que torna a integração convincente.
# ============================================================================
class NotaFiscalService
  def initialize(pedido)
    @pedido = pedido
  end

  # Emite a nota e devolve um Hash padronizado. Nunca quebra o fluxo: em caso de
  # erro, retorna { sucesso: false, erro: ... } e deixa o pedido seguir.
  def emitir
    adapter.emitir(@pedido)
  rescue => e
    Rails.logger.error("[NotaFiscalService] falha ao emitir NF-e: #{e.message}")
    { sucesso: false, erro: e.message }
  end

  private

  def provider
    (ENV["NFE_PROVIDER"].presence || "mock").downcase
  end

  def adapter
    case provider
    when "focus" then FocusAdapter.new
    else MockAdapter.new
    end
  end

  # --------------------------------------------------------------------------
  # Adapter MOCK — simula a emissão. Gera uma chave de acesso com a ESTRUTURA
  # oficial de 44 dígitos e dígito verificador válido (módulo 11).
  # --------------------------------------------------------------------------
  class MockAdapter
    CNPJ_EMITENTE = "12345678000199".freeze # CNPJ fictício fixo (demo)
    CUF_SP        = "35".freeze             # código da UF de São Paulo

    def emitir(pedido)
      numero = pedido.id.to_s.rjust(9, "0")  # nNF com 9 dígitos
      chave  = gerar_chave_acesso(pedido, numero)

      {
        sucesso:      true,
        status:       "autorizada",
        numero:       pedido.id.to_s.rjust(6, "0"),
        serie:        "001",
        chave_acesso: chave,
        protocolo:    "135#{Time.current.strftime('%y%m%d%H%M%S')}",
        emitida_em:   Time.current,
        danfe_url:    "https://nfe-demo.prowaycomputers.com/danfe/#{chave}.pdf",
        ambiente:     "homologacao (mock)"
      }
    end

    private

    # Monta a chave de 44 dígitos no layout oficial da SEFAZ:
    # cUF(2) AAMM(4) CNPJ(14) mod(2) serie(3) nNF(9) tpEmis(1) cNF(8) + DV(1)
    def gerar_chave_acesso(pedido, numero)
      aamm    = pedido.created_at.strftime("%y%m")   # ano+mês (ex.: 2611)
      modelo  = "55"                                  # NF-e de produto
      serie   = "001"
      tp_emis = "1"                                   # emissão normal
      codigo  = rand(10**8).to_s.rjust(8, "0")        # cNF (código numérico aleatório)
      base43  = "#{CUF_SP}#{aamm}#{CNPJ_EMITENTE}#{modelo}#{serie}#{numero}#{tp_emis}#{codigo}"
      "#{base43}#{digito_verificador(base43)}"
    end

    # Dígito verificador da NF-e: módulo 11, pesos ciclando de 2 a 9 (direita → esquerda).
    def digito_verificador(chave43)
      peso = 2
      soma = chave43.reverse.chars.sum do |digito|
        produto = digito.to_i * peso
        peso = (peso == 9 ? 2 : peso + 1)
        produto
      end
      resto = soma % 11
      dv = 11 - resto
      (dv >= 10 ? 0 : dv).to_s
    end
  end

  # --------------------------------------------------------------------------
  # Adapter REAL (Focus NFe) — esqueleto pronto para produção.
  # Em produção: ENV['NFE_PROVIDER']=focus + FOCUS_NFE_TOKEN + certificado A1.
  # --------------------------------------------------------------------------
  class FocusAdapter
    def emitir(_pedido)
      raise NotImplementedError,
            "Adapter Focus NFe requer token + certificado A1 (produção). " \
            "Em desenvolvimento, use NFE_PROVIDER=mock."
      # Esqueleto da chamada real (ativar em produção):
      #   token = ENV.fetch("FOCUS_NFE_TOKEN")
      #   uri   = URI("https://homologacao.focusnfe.com.br/v2/nfe?ref=pedido-#{pedido.id}")
      #   req   = Net::HTTP::Post.new(uri)
      #   req.basic_auth(token, "")
      #   req.body = montar_payload_nfe(pedido).to_json
      #   ... enviar, tratar retorno, devolver o MESMO Hash do MockAdapter ...
    end
  end
end
