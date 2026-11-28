# 💻 Proway Computers — E-commerce Full-Stack com Assistente de IA

[![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Angular](https://img.shields.io/badge/angular_20-%23DD0031.svg?style=for-the-badge&logo=angular&logoColor=white)](https://angular.io/)
[![Ruby on Rails](https://img.shields.io/badge/rails_7-%23CC0000.svg?style=for-the-badge&logo=ruby-on-rails&logoColor=white)](https://rubyonrails.org/)
[![PostgreSQL](https://img.shields.io/badge/postgresql-%23316192.svg?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-%2338B2AC.svg?style=for-the-badge&logo=tailwindcss&logoColor=white)](https://tailwindcss.com/)
[![Groq](https://img.shields.io/badge/IA-Groq_RAG-F55036?style=for-the-badge&logo=openai&logoColor=white)](https://groq.com/)
[![Mercado Pago](https://img.shields.io/badge/Mercado%20Pago-00B1EA?style=for-the-badge&logo=mercadopago&logoColor=white)](https://www.mercadopago.com.br/)

E-commerce de **produtos de informática e servidores** com catálogo, carrinho, checkout, pagamento online (Mercado Pago + PayPal), **cupons de desconto**, **cálculo de frete por CEP**, **emissão de NF-e + DANFE em PDF**, autenticação JWT com **proteção contra força bruta** e um **Assistente de Compras com IA (RAG)** que recomenda produtos e permite finalizar a compra pelo chat. Arquitetura de serviços **100% dockerizados**.

---

## 📑 Índice

- [Funcionalidades](#-funcionalidades)
- [Assistente de IA (RAG)](#-assistente-de-compras-com-ia-rag)
- [Arquitetura](#️-arquitetura)
- [Tecnologias](#-tecnologias)
- [Estrutura de diretórios](#-estrutura-de-diretórios)
- [Backend (Rails) em detalhe](#-backend-ruby-on-rails-em-detalhe)
- [Frontend (Angular) em detalhe](#-frontend-angular-em-detalhe)
- [Serviços Docker](#-serviços-docker)
- [Configuração (.env)](#️-configuração-env)
- [Como executar](#️-como-executar)
- [Portas e acessos](#-portas-e-acessos)
- [Testando pagamentos](#-testando-pagamentos)
- [Comandos úteis](#-comandos-úteis)
- [Segurança](#-segurança)
- [Decisões técnicas](#-decisões-técnicas)

---

## ✨ Funcionalidades

- 🛒 Catálogo de produtos (periféricos, notebooks, servidores) com página de detalhes.
- 🧮 Carrinho de compras (persistido em `localStorage`).
- 📦 Checkout em etapas (endereço, entrega, pagamento, revisão).
- 🎟️ **Cupons de desconto** com regras reais (percentual/fixo, valor mínimo, validade, limite de uso) validadas no servidor.
- 🚚 **Cálculo de frete por CEP** via ViaCEP — faixa por região + ajuste fino pela posição do CEP no estado, com *fallback* resiliente.
- 💳 Pagamento por **Mercado Pago** (Checkout Pro + PIX) e **PayPal**.
- 🧾 **Emissão de NF-e** + **DANFE em PDF** (chave de acesso de 44 dígitos no layout SEFAZ).
- 🔐 Autenticação completa (Devise + JWT): cadastro, login, esqueci/redefinir/alterar senha, confirmação de e-mail — com olhinho mostrar/ocultar senha.
- 🛡️ **Segurança reforçada**: bloqueio de conta por força bruta (lockable) + **Cloudflare Turnstile** contra bots.
- 📋 **Meus Pedidos** com histórico, exclusão em lote e **detalhes expansíveis** (itens com foto, extrato de valores, endereço, NF-e/DANFE).
- 📧 E-mails transacionais via Mailtrap: confirmação de compra, redefinição de senha, confirmação de conta e formulário de contato.
- 🍪 Banner de consentimento de cookies (LGPD).
- 🤖 **Assistente de IA (RAG)** com recomendação, adicionar ao carrinho e finalizar pelo chat.

---

## 🤖 Assistente de Compras com IA (RAG)

> _Grave um GIF curto do assistente e substitua a linha abaixo por:_ `![Demo do Assistente](docs/demo-ia.gif)`

O assistente usa **RAG (Retrieval-Augmented Generation)** para recomendar **apenas produtos que existem** na loja, sem "alucinar":

```mermaid
flowchart LR
  P[Pergunta do cliente] --> R[1. RETRIEVAL: busca produtos relevantes no catálogo]
  R --> A[2. AUGMENTED: monta o prompt com esses produtos]
  A --> G[3. GENERATION: o LLM gera a recomendação]
  G --> C[Chat: recomenda + Adicionar ao carrinho + Finalizar]
```

- **Retrieval:** `AssistenteService#buscar_relevantes` filtra o catálogo por palavra-chave (com normalização de acentos e radical de plural) + faixa de preço.
- **Augmented + Generation:** monta o `system prompt` com *grounding* (o modelo só pode citar produtos da lista) e chama o LLM.
- **Provedor configurável** via `AI_PROVIDER`: `mock` (padrão, sem chave), `groq`, `gemini` ou `claude` — arquitetura agnóstica de provedor.
- **Modo mock:** funciona **sem nenhuma chave** — ótimo para testar na hora. Para IA real, basta uma chave grátis (ex.: Groq `gsk_...`) no `.env`.

---

## 🏗️ Arquitetura

```mermaid
flowchart LR
  U[Cliente] --> F[Frontend<br/>Angular 20 + Nginx :4200]
  F -->|/api proxy| W[Backend<br/>Ruby on Rails :3000]
  W --> D[(PostgreSQL :5432)]
  W -->|REST| LLM[LLM<br/>Groq / Gemini / Claude]
  W -->|REST| VC[ViaCEP<br/>frete]
  W -->|SDK| MP[Mercado Pago / PayPal]
  W -->|SMTP| MT[Mailtrap]
  PGA[pgAdmin :8080] --> D
  NGK[ngrok] --> F
```

| Serviço | Papel | Stack |
|---|---|---|
| **frontend** | Interface + proxy da API | Angular 20 (build) + Nginx |
| **web** | Regras de negócio, auth, pagamentos, fiscal, IA | Ruby on Rails 7 |
| **db** | Banco de dados | PostgreSQL |
| **pgadmin** | Administração do banco | pgAdmin 4 |
| **ngrok** | Túnel público (retorno do pagamento) | ngrok |

---

## 🚀 Tecnologias

- **Frontend:** Angular 20 (standalone + SSR), Tailwind CSS, SASS, Angular Material, Font Awesome, PayPal JS, TypeScript, RxJS, Signals.
- **Backend:** Ruby 3.3 + Rails 7.0 (API), Devise + devise-jwt (+ `:lockable`, `:confirmable`), rack-cors, dotenv-rails, SDK Mercado Pago, Prawn (PDF/DANFE), Net::HTTP (LLM/ViaCEP), Puma.
- **Banco:** PostgreSQL + pgAdmin 4.
- **IA:** RAG com provedor agnóstico — Groq (`openai/gpt-oss-20b`), Google Gemini ou Claude via REST, com *fallback* mock.
- **Integrações:** Mercado Pago (Checkout Pro + PIX), PayPal, ViaCEP (frete), Cloudflare Turnstile, Mailtrap (SMTP).
- **Infra:** Docker, Docker Compose, Nginx, WSL2, ngrok.

---

## 📂 Estrutura de diretórios

```
proway-computers-ecommerce/
├── ECOMMERCE-BACKEND-RUBY-RAILS-ANGULAR-TAILWIND-SASS/
│  └── backend/                       # API Ruby on Rails
│     ├── app/
│     │  ├── controllers/api/v1/       # REST: checkouts, fretes, cupons, danfes, assistentes
│     │  ├── controllers/users/        # Devise: sessions, registrations, passwords, confirmations
│     │  ├── controllers/json_failure_app.rb  # respostas de erro da API em JSON
│     │  ├── models/                   # User, Order, Cupom
│     │  ├── services/                 # AssistenteService, FreteService, NotaFiscalService,
│     │  │                             #   DanfeService, ConfirmarPagamentoService, AplicarCupomService
│     │  └── mailers/                  # PedidoMailer, ContatoMailer
│     └── config/
│        ├── routes.rb
│        ├── initializers/devise.rb    # JWT + lockable + FailureApp
│        └── locales/devise.pt-BR.yml  # mensagens de auth em português
├── ECOMMERCE-FRONTEND-ANGULAR-TAILWIND-SASS-NODEJS/
│  ├── src/app/
│  │  ├── services/                    # auth, carrinho, produtos, frete, pedido, assistente
│  │  ├── checkout/                    # etapas do checkout
│  │  ├── carrinho/, pages/, auth/     # carrinho, páginas, telas de autenticação
│  │  └── shared/recaptcha/            # widget Turnstile
│  └── nginx.conf                      # proxy /api -> backend
├── docker-compose.yml
└── .env.example
```

---

## 🧠 Backend (Ruby on Rails) em detalhe

**Models (`app/models/`)**
- `User` — Devise + JWT com `:lockable` (anti-força-bruta) e `:confirmable`.
- `Order` — pedido (cart, endereço, entrega, pagamento, cupom, dados de NF-e).
- `Cupom` — cupom de desconto com regras de negócio (`self.table_name = "cupons"`).

**Controllers de autenticação (`app/controllers/users/`)** — Devise
- `SessionsController`, `RegistrationsController`, `PasswordsController`, `ConfirmationsController`.

**Controllers da API (`app/controllers/api/v1/`)**
- `CheckoutsController` — cria a preferência de pagamento, recebe os **webhooks** de Mercado Pago/PayPal e confirma o pedido.
- `FretesController` — cálculo de frete (ViaCEP por região). Público.
- `CuponsController` — valida e aplica cupons.
- `DanfesController` — gera e devolve o PDF da DANFE pela chave de acesso.
- `AssistentesController` — assistente de IA (RAG). Público.

**Services (`app/services/`)**
- `AssistenteService` — o cérebro do RAG (retrieval + prompt + LLM, com fallback mock).
- `FreteService` — frete por região via ViaCEP (+ ajuste por CEP); integração Melhor Envio dormente, pronta para produção.
- `NotaFiscalService` — emissão de NF-e (padrão adapter: mock/Focus NFe).
- `DanfeService` — geração do PDF da DANFE com Prawn.
- `ConfirmarPagamentoService` — orquestra: atualiza status → emite NF-e → envia e-mail (Service Object).
- `AplicarCupomService` — valida regras do cupom e calcula o desconto.

**Mailers:** `PedidoMailer` (confirmação de compra), `ContatoMailer` (contato) + mailer do Devise (confirmação de conta e reset de senha).

**Segurança (`config/initializers/devise.rb`)** — JWT, `:lockable` (5 tentativas → bloqueio, auto-unlock em 1h) e `JsonFailureApp` (erros de auth sempre em JSON).

---

## 🎨 Frontend (Angular) em detalhe

**Serviços (`src/app/services/`)**
- `AuthService` — login/cadastro, guarda o token JWT e os dados do usuário.
- `CarrinhoService` — carrinho persistido em `localStorage`.
- `ProdutosService` — catálogo (filtros por categoria, detalhes).
- `FreteService` — calcula o frete e resolve cidade/bairro pelo CEP (ViaCEP).
- `PedidoService` — pedidos e aplicação de cupom.
- `AssistenteService` — chat de IA.

**Componentes e páginas principais**
- `AssistenteIaComponent` — chat flutuante de IA (recomenda → adiciona ao carrinho → checkout).
- Autenticação (`auth/`): `LoginComponent`, `RegisterComponent`, `ForgotPasswordComponent`, `ResetPasswordComponent`, `ChangePasswordComponent`, `ConfirmarEmailComponent`.
- Catálogo e compra: `ProdutosComponent`, `DetalhesProdutoComponent`, `CarrinhoComponent`, `CheckoutPageComponent`, `MeusPedidosComponent` (com "Ver detalhes").
- Estrutura: `HomeComponent`, `HeaderComponent`, `FooterComponent`, `CookieBannerComponent`, `ContatoComponent`.

**Roteamento** — hash routing (`#/`), com rotas protegidas por `authGuard` (`/checkout`, `/meus-pedidos`, `/trocar-senha`).

**Nginx** — serve o Angular compilado e faz o proxy de `/api` → backend.

---

## 🐳 Serviços Docker

| Serviço | Imagem/Build | Porta | Função |
|---|---|---|---|
| `db` | postgres | 5432 | Banco de dados (com healthcheck) |
| `web` | build do backend | 3000 | API Rails (depende do db saudável) |
| `frontend` | build do frontend | 4200→80 | Angular compilado servido por Nginx |
| `pgadmin` | dpage/pgadmin4 | 8080 | Administração visual do banco |
| `ngrok` | ngrok/ngrok | — | Túnel público (retorno do pagamento) |

---

## ⚙️ Configuração (.env)

```bash
cp .env.example .env
```

| Variável | Descrição |
|---|---|
| `DB_USERNAME`, `DB_PASSWORD`, `POSTGRES_DB` | Credenciais do PostgreSQL |
| `APP_BASE_URL`, `FRONTEND_URL`, `CORS_ORIGINS` | URLs e origens do CORS |
| `MP_ACCESS_TOKEN`, `MP_PIX_ACCESS_TOKEN` | Mercado Pago (cartão / PIX) |
| `PAYPAL_*` | Credenciais do PayPal |
| `FRETE_CEP_ORIGEM` | CEP de origem para o cálculo de frete |
| `DEVISE_JWT_SECRET_KEY` | Segredo dos tokens JWT |
| `SMTP_*`, `MAILER_*` | Mailtrap (e-mail) |
| `RECAPTCHA_SECRET_KEY` | Cloudflare Turnstile (verificação no backend) |
| `AI_PROVIDER`, `AI_API_KEY`, `AI_MODEL` | Assistente de IA (`mock`/`groq`/`gemini`/`claude`) |
| `NGROK_AUTHTOKEN` | Túnel ngrok |

> ⚠️ O `.env` **nunca** vai para o Git (está no `.gitignore`). Versione só o `.env.example` (com placeholders).

---

## ▶️ Como executar

```bash
# 1. Clone
git clone https://github.com/santhiago3434/proway-computers-ecommerce.git
cd proway-computers-ecommerce

# 2. Configure o ambiente
cp .env.example .env      # preencha os valores (o assistente já funciona em modo mock sem chave)

# 3. Suba tudo
docker compose up -d --build

# 4. Prepare o banco
docker compose exec web bin/rails db:create db:migrate
```

Acesse **http://localhost:4200**. Para a IA "de verdade", coloque uma chave grátis (ex.: [Groq](https://console.groq.com/keys)) com `AI_PROVIDER=groq` + `AI_API_KEY=...` e rode `docker compose up -d --force-recreate web`.

---

## 🌐 Portas e acessos

| Serviço | URL |
|---|---|
| Frontend | http://localhost:4200 |
| API (Rails) | http://localhost:3000 |
| pgAdmin | http://localhost:8080 |
| PostgreSQL | localhost:5432 |

---

## 💳 Testando pagamentos

- **Mercado Pago (sandbox):** pague logado com um Comprador de teste, cartão com titular `APRO` e CPF `12345678909`.
- **PIX:** aprovação via simulação de sandbox.
- **Retorno automático + e-mail:** o Mercado Pago não redireciona para `localhost`; use o serviço `ngrok` para expor o frontend numa URL pública.

---

## 🧰 Comandos úteis

```bash
docker compose ps                                # o que está rodando
docker compose logs -f web                       # logs da API
docker compose up -d --force-recreate web        # recarrega o backend (após mudar .env)
docker compose up -d --build frontend            # rebuilda o frontend (após mudar o Angular)
docker compose stop                              # pausa tudo
```

---

## 🔒 Segurança

- Segredos ficam **apenas** no `.env` (ignorado pelo Git); só o `.env.example` é versionado.
- **Força bruta:** bloqueio de conta após 5 tentativas (Devise `:lockable`, auto-unlock em 1h) + **Cloudflare Turnstile** contra bots no login.
- **IDOR:** acesso a pedidos escopado por `current_user` — o usuário nunca alcança dado de outro mesmo trocando o ID na URL.
- **User enumeration:** mesma resposta para e-mail inexistente e senha errada — não dá para descobrir quais e-mails têm conta.
- **Pagamento:** os dados do cartão nunca passam pela aplicação — checkout delegado ao Mercado Pago (boa prática PCI-DSS).
- A **chave do LLM** fica no backend (`.env`), nunca exposta no frontend.

---

## 🧩 Decisões técnicas

- **Service Objects vs callbacks** — a confirmação de pagamento (status → NF-e → e-mail) foi extraída para um `ConfirmarPagamentoService`, evitando efeito colateral "mágico" em callback de model e mantendo o fluxo explícito e testável.
- **Padrão adapter na NF-e** — emissão com adapter mock em dev e a mesma interface do provedor real, pronta para plugar o Focus NFe em produção.
- **Frete resiliente** — cálculo por região via ViaCEP com *fallback* automático; o checkout nunca trava por indisponibilidade externa.
- **FailureApp JSON** — todas as falhas de autenticação respondem em JSON padronizado, para o frontend tratar de forma consistente.
- **Grounding no RAG** — o assistente só afirma o que está nos dados injetados no contexto, reduzindo alucinação.

---

## 👤 Autor

**Santhiago** — Desenvolvedor Full-Stack · Itanhaém, SP · [GitHub](https://github.com/santhiago3434)

> Projeto de estudo — full-stack dockerizado integrando frontend, API, banco, gateways de pagamento, emissão fiscal e um assistente de IA com RAG. 💻🤖🚀