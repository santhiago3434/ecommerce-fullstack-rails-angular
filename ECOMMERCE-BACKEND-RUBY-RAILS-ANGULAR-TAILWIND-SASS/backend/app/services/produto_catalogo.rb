# Catálogo de produtos usado como "base de conhecimento" do assistente de IA (RAG).
# É uma cópia enxuta do catálogo do frontend (interfaces/produtos.ts). A fonte da
# verdade continua no front; aqui é só o material que o backend consulta para
# recuperar (retrieval) e recomendar produtos que existem de verdade.
module ProdutoCatalogo
  PRODUTOS = [
    { id: 1,  nome: "Mouse Gamer NXT-2B45",        categoria: "Mouse",         preco: 439.00,   descricao: "Mouse gamer com botão de ajuste de DPI (até 7200 DPI), preciso e veloz para jogos." },
    { id: 2,  nome: "Monitor MAC RGB",             categoria: "Monitor",       preco: 1200.50,  descricao: "Monitor com design RGB voltado para quem exige performance visual." },
    { id: 3,  nome: "Teclado Randon Inspired",     categoria: "Teclado",       preco: 749.99,   descricao: "Teclado retroiluminado de perfil empresarial, ideal para home office." },
    { id: 4,  nome: "Fone Gamer STRONG DX-MFRGB",  categoria: "Fone de ouvido", preco: 599.99,  descricao: "Fone gamer da linha STRONG com qualidade de áudio para aproveitar o máximo dos jogos." },
    { id: 5,  nome: "Fone AEM Niving",             categoria: "Fone de ouvido", preco: 299.99,  descricao: "Fone de ouvido para os mais exigentes, alternativa mais acessível ao STRONG." },
    { id: 6,  nome: "Fone AEM Codec",              categoria: "Fone de ouvido", preco: 399.99,  descricao: "Fone de ouvido confortável com bom isolamento e áudio nítido." },
    { id: 7,  nome: "HD Sungae 1TB",               categoria: "Armazenamento", preco: 499.99,   descricao: "HD de 1TB com leitura de até 450 MB/s para armazenar muitos projetos." },
    { id: 8,  nome: "Combo Placa de Vídeo Zendesx", categoria: "Placa de vídeo", preco: 18449.99, descricao: "Combo de placas de vídeo de alto desempenho para jogos e cargas pesadas de IA." },
    { id: 9,  nome: "Processador Ryzen",           categoria: "Processador",   preco: 1000.00,  descricao: "Processador com clocks altos (até 4.6 GHz), ótimo custo-benefício." },
    { id: 10, nome: "Notebook TAIWIND",            categoria: "Notebook",      preco: 2500.00,  descricao: "Notebook com Intel Core i7, ideal para programadores; vem com Ubuntu." },
    { id: 11, nome: "Notebook VUE Mox",            categoria: "Notebook",      preco: 4500.00,  descricao: "Notebook com 2TB de capacidade para tarefas do dia a dia e trabalho pesado." },
    { id: 12, nome: "Mouse DREX Canion",           categoria: "Mouse",         preco: 20.00,    descricao: "Mouse Bluetooth ideal para iniciantes, simples e acessível." },
    { id: 13, nome: "Mouse RGBA Simplyfy",         categoria: "Mouse",         preco: 200.00,   descricao: "Mouse com iluminação RGB para aproveitar melhor os jogos." },
    { id: 14, nome: "Mouse STA VIx",               categoria: "Mouse",         preco: 50.00,    descricao: "Mouse sem fio para conectar com praticidade sem sair de casa." },
    { id: 15, nome: "Teclado Navigaex Daemon",     categoria: "Teclado",       preco: 159.99,   descricao: "Teclado com vários recursos integrados em um só dispositivo." },

    # --- Servidores e computadores corporativos (16 a 30) ---
    { id: 16, nome: "Dell Power 7000",             categoria: "Servidor",      preco: 4399.00,  descricao: "Servidor Dell Power 7000 para pequenas operações." },
    { id: 17, nome: "Dell T360 PowerEdge",         categoria: "Servidor",      preco: 12000.00, descricao: "Servidor torre Dell PowerEdge para alto desempenho corporativo." },
    { id: 18, nome: "Lenovo ThinkSystem TT250V3",  categoria: "Servidor",      preco: 9499.00,  descricao: "Servidor Lenovo para ambientes corporativos e virtualização." },
    { id: 19, nome: "Dell PowerEdge XE8640",       categoria: "Servidor",      preco: 15000.00, descricao: "Servidor rack Dell PowerEdge XE8640 para cargas intensas e IA." },
    { id: 20, nome: "Dell PowerEdge R760xs",       categoria: "Servidor",      preco: 13499.00, descricao: "Servidor rack Dell PowerEdge R760xs, versátil para data centers." },
    { id: 21, nome: "Dell PowerEdge T560",         categoria: "Servidor",      preco: 11999.00, descricao: "Servidor torre Dell PowerEdge T560 para muitos usuários simultâneos." },
    { id: 22, nome: "Servidores Lenovo ThinkSystem", categoria: "Servidor",    preco: 8999.00,  descricao: "Linha de servidores Lenovo ThinkSystem para empresas em crescimento." },
    { id: 23, nome: "Lenovo ThinkSystem ST650V2",  categoria: "Servidor",      preco: 10499.00, descricao: "Servidor torre Lenovo ST650V2, robusto para virtualização." },
    { id: 24, nome: "Lenovo ThinkSystem ST50",     categoria: "Servidor",      preco: 5499.00,  descricao: "Servidor torre Lenovo ST50, entrada acessível para pequenas empresas." },
    { id: 25, nome: "Dell PowerEdge R360",         categoria: "Servidor",      preco: 7999.00,  descricao: "Servidor rack Dell PowerEdge R360 compacto e eficiente." },
    { id: 26, nome: "Monitor Dell Alienware AW2725DM", categoria: "Monitor",   preco: 1200.50,  descricao: "Monitor gamer Dell Alienware AW2725DM de alta taxa de atualização." },
    { id: 27, nome: "Laptop Dell Alienware AC16250", categoria: "Notebook",    preco: 2500.00,  descricao: "Notebook gamer Alienware AC16250 para jogos e trabalho pesado." },
    { id: 28, nome: "Desktop Dell Alienware ACT1250", categoria: "Desktop",    preco: 3999.00,  descricao: "Computador gamer Alienware ACT1250 de alto desempenho." },
    { id: 29, nome: "Desktop Dell Alienware ACT1250 (variação)", categoria: "Desktop", preco: 4199.00, descricao: "Versão alternativa do desktop gamer Alienware ACT1250." },
    { id: 30, nome: "Notebook Dell 16 MC16250 Pro Max", categoria: "Notebook", preco: 9999.00,  descricao: "Notebook Dell 16 MC16250 Pro Max, topo de linha para uso profissional." }
  ].freeze

  def self.todos
    PRODUTOS
  end
end
