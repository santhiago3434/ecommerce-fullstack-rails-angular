require "net/http"
require "json"
require "uri"

# ============================================================================
# AssistenteService — Assistente de compras com IA usando RAG.
#
# RAG = Retrieval-Augmented Generation. O fluxo é:
#   1) RETRIEVAL  -> busca no catálogo os produtos relevantes para a pergunta.
#   2) AUGMENTED  -> monta um prompt colocando ESSES produtos como contexto.
#   3) GENERATION -> pede ao LLM uma recomendação baseada só nesse contexto.
#
# Assim o modelo recomenda produtos que EXISTEM na loja (não "alucina").
#
# Funciona em 4 modos, definidos por ENV['AI_PROVIDER']:
#   - "mock"   (padrão): resposta local, sem chamar IA nenhuma. Zero custo/config.
#   - "gemini": chama a API do Google Gemini (chave grátis do Google AI Studio).
#   - "claude": chama a API da Anthropic (Claude).
#   - "groq":   chama a API do Groq (compatível com OpenAI, chave grátis gsk_...).
# Se não houver AI_API_KEY, cai automaticamente no modo mock.
# ============================================================================
class AssistenteService
  MAX_PRODUTOS = 5

  # Palavras comuns que não ajudam na busca (para não poluir o score).
  PALAVRAS_IGNORADAS = %w[
    que para com uma quero preciso queria gostaria mais menos ate melhor voce
    voces tem teria algum alguma qual quais isso por favor gostava tenho estou
    procurando quero comprar preco preços barato caro qual e do da de para
  ].freeze

  # Ponto de entrada. Recebe a mensagem do cliente e devolve um hash com a
  # resposta em texto, os produtos recuperados e o modo usado.
  def responder(mensagem)
    mensagem = mensagem.to_s.strip
    return resposta_vazia if mensagem.empty?

    relevantes = buscar_relevantes(mensagem)          # (1) RETRIEVAL
    resposta   = gerar_resposta(mensagem, relevantes) # (2) + (3) AUGMENTED GENERATION
    { resposta: resposta, produtos: relevantes, modo: provider }
  end

  private

  def provider
    (ENV["AI_PROVIDER"].presence || "mock").downcase
  end

  def api_key
    ENV["AI_API_KEY"].presence
  end

  # ---------------------------------------------------------------------------
  # (1) RETRIEVAL — a parte "R" do RAG.
  # Aqui é uma busca simples por palavras-chave + faixa de preço. (Em produção
  # usaríamos embeddings/busca vetorial; para aprender e demonstrar, keyword já
  # mostra muito bem a ideia.)
  # ---------------------------------------------------------------------------
  def buscar_relevantes(mensagem)
    texto  = normalizar(mensagem)
    teto   = preco_maximo(mensagem)
    # depois
    termos = texto.split(/\s+/)
                  .reject { |t| t.length < 3 || PALAVRAS_IGNORADAS.include?(t) }
                  .map   { |t| radical(t) }   # tira plural: "servidores" -> "servidor"

    candidatos = ProdutoCatalogo::PRODUTOS.map do |p|
      alvo  = normalizar("#{p[:nome]} #{p[:descricao]} #{p[:categoria]}")
      score = termos.count { |t| alvo.include?(t) }
      { produto: p, score: score }
    end

    # Filtra por preço, se o cliente deu um teto ("até 3 mil", "R$ 5000"...).
    candidatos.select! { |c| c[:produto][:preco] <= teto } if teto

    ordenados = candidatos.sort_by { |c| [-c[:score], c[:produto][:preco]] }
    com_match = ordenados.select { |c| c[:score] > 0 }

    # Se nada casou por palavra, devolve as opções mais baratas (dentro do teto).
    escolhidos = (com_match.any? ? com_match : ordenados).first(MAX_PRODUTOS)
    escolhidos.map { |c| c[:produto] }
  end

  # Detecta um preço-teto na frase. Ex.: "até 3 mil", "no máximo 5000", "R$ 4.000".
  def preco_maximo(mensagem)
    m = normalizar(mensagem)
    if (mil = m.match(/(?:ate|menos de|maximo|max|orcamento|budget)[^\d]{0,12}(\d+(?:[.,]\d+)?)\s*mil/))
      return mil[1].tr(",", ".").to_f * 1000
    end
    if (val = m.match(/(?:ate|menos de|maximo|max|r\$)\s*([\d.]{2,})/))
      return val[1].delete(".").to_f
    end
    nil
  end

  # Tira acentos e deixa minúsculo para comparar sem tropeçar em acentuação.
  def normalizar(s)
    s.to_s.downcase.tr(
      "áàâãäéèêëíìîïóòôõöúùûüç",
      "aaaaaeeeeiiiiooooouuuuc"
    )
  end

   # Reduz plural simples do português ao radical, p/ casar "servidores" com "servidor".
  def radical(palavra)
    return palavra.sub(/es$/, "") if palavra.length > 4 && palavra.end_with?("es")
    return palavra.sub(/s$/, "")  if palavra.length > 3 && palavra.end_with?("s")
    palavra
  end

  # ---------------------------------------------------------------------------
  # (2) AUGMENTED + (3) GENERATION
  # Monta o prompt com os produtos recuperados e chama o provedor escolhido.
  # ---------------------------------------------------------------------------
  def gerar_resposta(mensagem, produtos)
    system_prompt = prompt_sistema
    user_prompt   = <<~TXT
      Pergunta do cliente: "#{mensagem}"

      Produtos disponíveis na loja (recomende SOMENTE a partir desta lista):
      #{formatar_catalogo(produtos)}
    TXT

    case provider
    when "gemini" then api_key ? chamar_gemini(system_prompt, user_prompt) : resposta_mock(mensagem, produtos)
    when "claude" then api_key ? chamar_claude(system_prompt, user_prompt) : resposta_mock(mensagem, produtos)
    when "groq"   then api_key ? chamar_groq(system_prompt, user_prompt)   : resposta_mock(mensagem, produtos)
    else resposta_mock(mensagem, produtos)
    end
  rescue => e
    Rails.logger.error("[AssistenteService] falha no LLM (#{provider}): #{e.message}")
    resposta_mock(mensagem, produtos) +
      "\n\n(Obs.: não consegui falar com a IA agora, então mostrei uma resposta local.)"
  end

  def prompt_sistema
    <<~TXT
      Você é o assistente de vendas da Proway Computers, uma loja de informática e servidores.
      Sua tarefa é recomendar os melhores produtos para a necessidade do cliente usando
      SOMENTE os produtos da lista fornecida — nunca invente itens fora da lista.
      Para cada recomendação, cite o nome e o preço em reais e explique em uma frase por que
      ele atende. Seja simpático, direto e responda em português do Brasil. Se nenhum produto
      da lista atender, diga isso com honestidade e sugira o cliente detalhar melhor o que precisa.
Responda em texto simples, sem Markdown: nao use ** para negrito nem # para titulos.
    TXT
  end

  def formatar_catalogo(produtos)
    return "(nenhum produto encontrado para esta busca)" if produtos.empty?

    produtos.map do |p|
      "- #{p[:nome]} | categoria: #{p[:categoria]} | preço: R$ #{format('%.2f', p[:preco])} | #{p[:descricao]}"
    end.join("\n")
  end

  # ---------------------------------------------------------------------------
  # Modo MOCK — resposta local, sem IA. Deixa o demo funcionando sem chave.
  # ---------------------------------------------------------------------------
  def resposta_mock(mensagem, produtos)
    if produtos.empty?
      return "Não encontrei produtos que combinem com \"#{mensagem}\". " \
             "Pode me dizer o tipo de produto (mouse, notebook, servidor...) e uma faixa de preço?"
    end

    itens = produtos.first(3).map do |p|
      "• #{p[:nome]} — R$ #{format('%.2f', p[:preco])} (#{p[:categoria]})"
    end.join("\n")

    "Separei estas opções da nossa loja para você:\n\n#{itens}\n\n" \
    "(Modo demonstração — sem IA conectada. Defina AI_PROVIDER e AI_API_KEY no .env " \
    "para respostas geradas por IA de verdade.)"
  end

  # ---------------------------------------------------------------------------
  # Chamada ao Google Gemini (REST). Chave grátis: https://aistudio.google.com
  # ---------------------------------------------------------------------------
  def chamar_gemini(system_prompt, user_prompt)
    modelo = ENV["AI_MODEL"].presence || "gemini-3.5-flash"
    uri = URI("https://generativelanguage.googleapis.com/v1beta/models/#{modelo}:generateContent?key=#{api_key}")

    corpo = {
      system_instruction: { parts: [{ text: system_prompt }] },
      contents: [{ role: "user", parts: [{ text: user_prompt }] }]
    }

    dados = post_json(uri, corpo)
    texto = dados.dig("candidates", 0, "content", "parts", 0, "text").to_s.strip
    texto.empty? ? resposta_mock(user_prompt, []) : texto
  end

  # ---------------------------------------------------------------------------
  # Chamada à Anthropic / Claude (REST). Chave: https://console.anthropic.com
  # ---------------------------------------------------------------------------
  def chamar_claude(system_prompt, user_prompt)
    modelo = ENV["AI_MODEL"].presence || "claude-haiku-4-5-20251001"
    uri = URI("https://api.anthropic.com/v1/messages")

    corpo = {
      model: modelo,
      max_tokens: 600,
      system: system_prompt,
      messages: [{ role: "user", content: user_prompt }]
    }
    headers = {
      "x-api-key" => api_key,
      "anthropic-version" => "2023-06-01",
      "content-type" => "application/json"
    }

    dados = post_json(uri, corpo, headers)
    texto = dados.dig("content", 0, "text").to_s.strip
    texto.empty? ? resposta_mock(user_prompt, []) : texto
  end

  # ---------------------------------------------------------------------------
  # Chamada ao Groq (formato compatível com OpenAI). Chave grátis (gsk_...):
  # https://console.groq.com/keys
  # ---------------------------------------------------------------------------
  def chamar_groq(system_prompt, user_prompt)
    modelo = ENV["AI_MODEL"].presence || "llama-3.3-70b-versatile"
    uri = URI("https://api.groq.com/openai/v1/chat/completions")

    corpo = {
      model: modelo,
      max_tokens: 600,
      temperature: 0.4,
      messages: [
        { role: "system", content: system_prompt },
        { role: "user",   content: user_prompt }
      ]
    }
    headers = {
      "Authorization" => "Bearer #{api_key}",
      "content-type"  => "application/json"
    }

    dados = post_json(uri, corpo, headers)
    texto = dados.dig("choices", 0, "message", "content").to_s.strip
    texto.empty? ? resposta_mock(user_prompt, []) : texto
  end

  # Helper genérico de POST JSON com timeouts.
  def post_json(uri, corpo, headers = { "content-type" => "application/json" })
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = 8
    http.read_timeout = 25

    req = Net::HTTP::Post.new(uri)
    headers.each { |k, v| req[k] = v }
    req.body = corpo.to_json

    resp = http.request(req)
    unless resp.code.to_i.between?(200, 299)
      raise "HTTP #{resp.code} — #{resp.body.to_s[0, 300]}"
    end
    JSON.parse(resp.body)
  end

  def resposta_vazia
    {
      resposta: "Como posso ajudar? Me diga o que você procura — por exemplo: " \
                "\"um notebook até R$ 3 mil\" ou \"um servidor para 50 usuários\".",
      produtos: [],
      modo: provider
    }
  end
end