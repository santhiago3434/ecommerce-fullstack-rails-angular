require "prawn"
require "prawn/table"

# ============================================================================
# DanfeService — gera o PDF da DANFE (Documento Auxiliar da NF-e) de um pedido.
#
# A DANFE é o documento VISUAL/impresso da nota fiscal — NÃO exige certificado
# digital (diferente da emissão real). Montamos com a biblioteca Prawn a partir
# dos dados que o pedido já guarda (itens, endereço, entrega, chave de acesso).
# ============================================================================
class DanfeService
  EMITENTE_NOME = "Proway Computers LTDA".freeze
  EMITENTE_CNPJ = "43.434.343/9999-99".freeze
  EMITENTE_END  = "Av. da Praia, 1500 - Centro - Itanhaém/SP".freeze

  # tokens de cor (sem #)
  AZUL  = "1A2233".freeze
  CINZA = "64718A".freeze
  LINHA = "DDE3EC".freeze
  VERDE = "16A34A".freeze
  FUNDO = "F3F5F8".freeze

  def initialize(pedido)
    @pedido   = pedido
    @itens    = parse(@pedido.cart) || []
    @endereco = parse(@pedido.address) || {}
    @entrega  = parse(@pedido.delivery) || {}
  end

  # Retorna o binário do PDF (string) pronto pra send_data.
  def gerar
    pdf = Prawn::Document.new(page_size: "A4", margin: 36)
    cabecalho(pdf)
    chave_box(pdf)
    partes(pdf)
    tabela_itens(pdf)
    totais(pdf)
    rodape(pdf)
    pdf.render
  end

  private

  def cabecalho(pdf)
    pdf.fill_color AZUL
    pdf.text "DANFE", size: 22, style: :bold
    pdf.fill_color CINZA
    pdf.text "Documento Auxiliar da Nota Fiscal Eletrônica", size: 9
    pdf.move_down 6
    pdf.fill_color AZUL
    pdf.text "NF-e nº #{@pedido.nfe_numero}   ·   Série 001   ·   Status: #{@pedido.nfe_status.to_s.upcase}", size: 9, style: :bold
    pdf.fill_color CINZA
    pdf.text "Protocolo de autorização: #{@pedido.nfe_protocolo}", size: 9
    pdf.text "Emitida em: #{@pedido.nfe_emitida_em&.strftime('%d/%m/%Y %H:%M')}", size: 9
    pdf.move_down 8
    pdf.stroke_color LINHA
    pdf.stroke_horizontal_rule
    pdf.move_down 12
  end

  def chave_box(pdf)
    pdf.fill_color CINZA
    pdf.text "CHAVE DE ACESSO", size: 7, style: :bold
    pdf.move_down 2
    pdf.fill_color AZUL
    pdf.text formatar_chave(@pedido.nfe_chave_acesso), size: 12, style: :bold
    pdf.move_down 12
  end

  def partes(pdf)
    pdf.fill_color CINZA
    pdf.text "EMITENTE", size: 7, style: :bold
    pdf.fill_color AZUL
    pdf.text EMITENTE_NOME, size: 10, style: :bold
    pdf.fill_color CINZA
    pdf.text "CNPJ: #{EMITENTE_CNPJ}", size: 8
    pdf.text EMITENTE_END, size: 8
    pdf.move_down 8

    pdf.fill_color CINZA
    pdf.text "DESTINATÁRIO", size: 7, style: :bold
    pdf.fill_color AZUL
    pdf.text (@pedido.emailCliente.presence || "Cliente"), size: 10
    pdf.fill_color CINZA
    end_txt = [@endereco["rua"], @endereco["numero"]].compact.reject(&:blank?).join(", ")
    cidade  = [@endereco["cidade"], @endereco["estado"]].compact.reject(&:blank?).join("/")
    pdf.text [end_txt, cidade].reject(&:blank?).join(" - "), size: 8 unless end_txt.blank? && cidade.blank?
    pdf.text "Entrega: #{@entrega['nome']} (#{@entrega['prazo']})", size: 8 if @entrega["nome"].present?
    pdf.move_down 12
  end

  def tabela_itens(pdf)
    pdf.fill_color CINZA
    pdf.text "PRODUTOS / SERVIÇOS", size: 7, style: :bold
    pdf.move_down 4
    pdf.fill_color AZUL

    dados = [["Descrição", "Qtd", "Vl. Unit.", "Total"]]
    @itens.each do |it|
      qtd   = (it["quantidadeSelecionada"] || it["quantidade"] || 1).to_i
      preco = it["preco"].to_f
      dados << [it["nome"].to_s, qtd.to_s, reais(preco), reais(preco * qtd)]
    end

    pdf.table(dados, width: pdf.bounds.width, header: true,
      cell_style: { size: 9, borders: [:bottom], border_color: LINHA, padding: [6, 5] }) do |t|
      t.row(0).font_style = :bold
      t.row(0).background_color = FUNDO
      t.column(0).align = :left
      t.columns(1..3).align = :right
      t.columns(1).width = 45
    end
    pdf.move_down 12
  end

  def totais(pdf)
    subtotal = @itens.sum { |it| it["preco"].to_f * (it["quantidadeSelecionada"] || it["quantidade"] || 1).to_i }
    frete    = @entrega["valor"].to_f
    total    = @pedido.total.to_f
    desconto = [subtotal + frete - total, 0].max

    linha_total(pdf, "Subtotal dos produtos", reais(subtotal))
    linha_total(pdf, "Frete", "+ #{reais(frete)}") if frete > 0
    linha_total(pdf, "Desconto", "- #{reais(desconto)}", cor: VERDE) if desconto > 0
    pdf.move_down 4
    linha_total(pdf, "VALOR TOTAL DA NOTA", reais(total), bold: true)
  end

  def linha_total(pdf, rotulo, valor, bold: false, cor: AZUL)
    estilo = bold ? :bold : :normal
    largura = pdf.bounds.width
    y = pdf.cursor
    pdf.fill_color(bold ? AZUL : CINZA)
    pdf.text_box rotulo, at: [largura - 220, y], width: 150, align: :right, size: (bold ? 11 : 9), style: estilo
    pdf.fill_color cor
    pdf.text_box valor, at: [largura - 60, y], width: 60, align: :right, size: (bold ? 12 : 9), style: estilo
    pdf.move_down(bold ? 18 : 14)
  end

  def rodape(pdf)
    pdf.move_down 20
    pdf.stroke_color LINHA
    pdf.stroke_horizontal_rule
    pdf.move_down 6
    pdf.fill_color CINZA
    pdf.text "Documento gerado para fins de demonstração do projeto Proway Computers. " \
             "A chave de acesso acima segue o layout oficial da SEFAZ (44 dígitos + DV módulo 11).",
             size: 7, align: :center
  end

  # ---------- helpers ----------

  def formatar_chave(chave)
    chave.to_s.gsub(/\D/, "").scan(/.{1,4}/).join(" ")
  end

  def reais(v)
    inteiro, dec = format("%.2f", v.to_f).split(".")
    inteiro = inteiro.reverse.gsub(/(\d{3})(?=\d)/, '\\1.').reverse
    "R$ #{inteiro},#{dec}"
  end

  def parse(valor)
    return nil if valor.blank?
    return valor if valor.is_a?(Array) || valor.is_a?(Hash)
    JSON.parse(valor)
  rescue StandardError
    nil
  end
end
