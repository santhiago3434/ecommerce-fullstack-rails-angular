# ════════════════════════════════════════════════════════════════════════
# LEGENDA:  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = bata o olho e siga
# ════════════════════════════════════════════════════════════════════════
require 'net/http'
require 'uri'
require 'json'

# FreteService — calcula frete SEM depender de contrato/credencial.
#   1) Descobre a REGIÃO do destino via ViaCEP (salto grande: Sul ≠ Norte).
#   2) Aplica um AJUSTE FINO pela posição do CEP dentro do estado
#      (proxy de distância: capital ≈ desconto, interior/litoral ≈ acréscimo).
#   Resultado: dois CEPs do mesmo estado já diferem. Melhor Envio fica dormente.
class FreteService
  # 🔁 PADRÃO — mapa UF → região. "De/para", consultaria. Skim.
  REGIOES = {
    'SP' => :sudeste, 'RJ' => :sudeste, 'MG' => :sudeste, 'ES' => :sudeste,
    'PR' => :sul, 'SC' => :sul, 'RS' => :sul,
    'GO' => :centro_oeste, 'MT' => :centro_oeste, 'MS' => :centro_oeste, 'DF' => :centro_oeste,
    'BA' => :nordeste, 'SE' => :nordeste, 'AL' => :nordeste, 'PE' => :nordeste, 'PB' => :nordeste,
    'RN' => :nordeste, 'CE' => :nordeste, 'PI' => :nordeste, 'MA' => :nordeste,
    'AM' => :norte, 'PA' => :norte, 'AC' => :norte, 'RO' => :norte, 'RR' => :norte,
    'AP' => :norte, 'TO' => :norte
  }.freeze

  # ⭐ LÓGICA — TABELA BASE por região. Origem = SP (Sudeste): mais longe, maior base/prazo.
  TABELA = {
    sudeste:      { nome: 'Sudeste',      base: 18.0, prazo: 3 },
    sul:          { nome: 'Sul',          base: 24.0, prazo: 5 },
    centro_oeste: { nome: 'Centro-Oeste', base: 30.0, prazo: 6 },
    nordeste:     { nome: 'Nordeste',     base: 36.0, prazo: 8 },
    norte:        { nome: 'Norte',        base: 45.0, prazo: 11 }
  }.freeze

  # 🔁 PADRÃO — faixa de CEP (de..até) de cada UF, como inteiro de 8 díg. (aprox. oficial).
  #    Serve só pra saber "quão fundo" o CEP está no estado. Skim.
  UF_FAIXA = {
    'SP' => [1_000_000, 19_999_999], 'RJ' => [20_000_000, 28_999_999], 'ES' => [29_000_000, 29_999_999],
    'MG' => [30_000_000, 39_999_999], 'BA' => [40_000_000, 48_999_999], 'SE' => [49_000_000, 49_999_999],
    'PE' => [50_000_000, 56_999_999], 'AL' => [57_000_000, 57_999_999], 'PB' => [58_000_000, 58_999_999],
    'RN' => [59_000_000, 59_999_999], 'CE' => [60_000_000, 63_999_999], 'PI' => [64_000_000, 64_999_999],
    'MA' => [65_000_000, 65_999_999], 'PA' => [66_000_000, 68_899_999], 'AP' => [68_900_000, 68_999_999],
    'AM' => [69_000_000, 69_299_999], 'RR' => [69_300_000, 69_399_999], 'AC' => [69_900_000, 69_999_999],
    'DF' => [70_000_000, 73_699_999], 'GO' => [72_800_000, 76_799_999], 'TO' => [77_000_000, 77_999_999],
    'RO' => [76_800_000, 76_999_999], 'MT' => [78_000_000, 78_899_999], 'MS' => [79_000_000, 79_999_999],
    'PR' => [80_000_000, 87_999_999], 'SC' => [88_000_000, 89_999_999], 'RS' => [90_000_000, 99_999_999]
  }.freeze

  TAXA_KG      = 6.0  # R$ por kg somados à base
  AMPLITUDE_UF = 12.0 # variação máx. (R$) do começo ao fim da faixa da UF

  def initialize
    @token  = ENV['MELHOR_ENVIO_TOKEN']
    @origem = ENV['FRETE_CEP_ORIGEM'].presence&.gsub(/\D/, '') || '01001000' # Praça da Sé, SP
    @base   = ENV['MELHOR_ENVIO_SANDBOX'].to_s == 'false' ?
                'https://www.melhorenvio.com.br' :
                'https://sandbox.melhorenvio.com.br'
  end

  # ⭐ LÓGICA — PONTO DE ENTRADA. Valida o CEP e decide o caminho.
  #    Qualquer erro inesperado → mock cru (nunca deixa o checkout na mão).
  def calcular(cep_destino, itens = [])
    destino = cep_destino.to_s.gsub(/\D/, '')
    return { erro: 'CEP inválido. Use 8 dígitos.' } unless destino.length == 8

    if melhor_envio_ativo?
      calcular_melhor_envio(destino, itens)
    else
      calcular_por_regiao(destino, itens)
    end
  rescue StandardError => e
    Rails.logger.error("Erro ao calcular frete: #{e.message}")
    calcular_mock(cep_destino.to_s.gsub(/\D/, ''), itens)
  end

  private

  # ⭐ LÓGICA — O CORAÇÃO. região (base) + ajuste intra-estado + peso.
  #    PAC/SEDEX/Jadlog derivam do mesmo `base`. Devolve bairro/cidade/uf pra UI.
  def calcular_por_regiao(destino, itens)
    info = consultar_viacep(destino)
    return calcular_mock(destino, itens) if info.nil?       # ViaCEP fora do ar → fallback
    return { erro: 'CEP não encontrado.' } if info['erro']  # CEP inexistente

    uf     = info['uf']
    tab    = TABELA[regiao_por_uf(uf)]
    peso   = peso_total(itens)
    base   = (tab[:base] + ajuste_intra_uf(destino.to_i, uf) + peso * TAXA_KG).round(2)

    {
      uf:     uf,
      cidade: info['localidade'],
      bairro: info['bairro'],
      regiao: tab[:nome],
      opcoes: [
        { servico: 'PAC',             preco: base,                  prazo: tab[:prazo] },
        { servico: 'SEDEX',           preco: (base * 1.8).round(2), prazo: [tab[:prazo] / 2, 1].max },
        { servico: 'Jadlog .Package', preco: (base * 1.3).round(2), prazo: (tab[:prazo] * 0.7).ceil }
      ]
    }
  end

  # ⭐ LÓGICA — AJUSTE FINO: onde o CEP está na faixa da UF (0 = início, 1 = fim).
  #    Centrado em 0.5 → capital tende a desconto, interior/litoral a acréscimo.
  #    É o que faz Diadema e Itanhaém (ambos SP) terem preços diferentes.
  def ajuste_intra_uf(cep_int, uf)
    de, ate = UF_FAIXA[uf]
    return 0.0 if de.nil? || ate <= de

    pos = (cep_int - de).to_f / (ate - de)
    pos = 0.0 if pos.negative?
    pos = 1.0 if pos > 1.0
    ((pos - 0.5) * AMPLITUDE_UF).round(2)
  end

  # ⭐ LÓGICA — a chamada externa ao ViaCEP, com timeouts: se travar, devolve nil
  #    e quem chamou cai no mock (checkout nunca pendura).
  def consultar_viacep(cep)
    uri = URI("https://viacep.com.br/ws/#{cep}/json/")
    res = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true,
                          open_timeout: 5, read_timeout: 5) do |http|
      http.get(uri.request_uri)
    end
    return nil unless res.is_a?(Net::HTTPSuccess)
    JSON.parse(res.body)
  rescue StandardError
    nil
  end

  # 🔁 PADRÃO — lookups/ helpers. Skim.
  def regiao_por_uf(uf)
    REGIOES[uf.to_s.upcase] || :sudeste
  end

  def peso_total(itens)
    qtd = itens.blank? ? 1 : itens.sum { |i| (i['quantidade'] || 1).to_i }
    [qtd * 0.5, 0.5].max
  end

  # 🔁 PADRÃO — fallback cru por 1º dígito (só se o ViaCEP cair). Mantém mock: true.
  def calcular_mock(destino, itens)
    peso   = peso_total(itens)
    regiao = destino.to_s[0].to_i
    base   = 20 + (regiao * 3) + (peso * 5)
    {
      opcoes: [
        { servico: 'PAC',             preco: base.round(2),         prazo: 7 + regiao },
        { servico: 'SEDEX',           preco: (base * 1.8).round(2), prazo: 2 + (regiao / 3) },
        { servico: 'Jadlog .Package', preco: (base * 1.3).round(2), prazo: 4 + (regiao / 2) }
      ],
      mock: true
    }
  end

  # ---------- Melhor Envio (DORMENTE — produção, requer contrato + token) ----------
  def melhor_envio_ativo?
    ENV['MELHOR_ENVIO_ATIVO'].to_s == 'true' && @token.present?
  end

  def calcular_melhor_envio(destino, itens)
    uri   = URI("#{@base}/api/v2/me/shipment/calculate")
    corpo = { from: { postal_code: @origem }, to: { postal_code: destino }, products: montar_produtos(itens) }

    req = Net::HTTP::Post.new(uri)
    req['Authorization'] = "Bearer #{@token}"
    req['Content-Type']  = 'application/json'
    req['Accept']        = 'application/json'
    req['User-Agent']    = 'ProwayComputers (contato@prowaycomputers.com.br)'
    req.body = corpo.to_json

    res   = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.request(req) }
    dados = JSON.parse(res.body)

    opcoes = Array(dados).filter_map do |o|
      next if o['error'].present? || o['price'].blank?
      { servico: [o.dig('company', 'name'), o['name']].compact.join(' ').strip,
        preco: o['price'].to_f, prazo: o['delivery_time'].to_i }
    end

    opcoes.any? ? { opcoes: opcoes } : calcular_por_regiao(destino, itens)
  end

  def montar_produtos(itens)
    itens = [{ 'preco' => 100, 'quantidade' => 1 }] if itens.blank?
    itens.map do |it|
      { width: 15, height: 10, length: 20, weight: 0.5,
        insurance_value: it['preco'].to_f, quantity: (it['quantidade'] || 1).to_i }
    end
  end
end