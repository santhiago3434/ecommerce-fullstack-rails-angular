Rails.application.routes.draw do
  # Autenticação (Devise + JWT).
  # Fora do namespace para usar os controllers Users::... e ainda gerar /api/v1/login, etc.
  devise_for :users,
             path: 'api/v1',
             path_names: {
               sign_in: 'login',
               sign_out: 'logout',
               registration: 'signup',
               password: 'password'
             },
             controllers: {
               sessions: 'users/sessions',
               registrations: 'users/registrations',
               passwords: 'users/passwords',
               confirmations: 'users/confirmations'
             }

  # ⭐ Checa se um token de redefinicao ainda e valido, SEM consumi-lo
  post 'api/v1/password/check', to: 'users/passwords#check'

  namespace :api do
     namespace :v1 do
      # Troca de senha do usuário logado
      put 'account/password', to: 'accounts#update_password'

      # ⭐ WebAuthn/passkey — cadastro (logado) e desbloqueio pós-trava (público)
      post 'webauthn/register/options', to: 'webauthn#register_options'
      post 'webauthn/register/verify',  to: 'webauthn#register_verify'
      post 'webauthn/unlock/options',   to: 'webauthn#unlock_options'
      post 'webauthn/unlock/verify',    to: 'webauthn#unlock_verify'
      post 'webauthn/login/options',    to: 'webauthn#login_options'
      post 'webauthn/login/verify',     to: 'webauthn#login_verify'
      post 'face/enroll', to: 'face#enroll'
      post 'face/login',  to: 'face#login'

      # Cálculo de frete (Melhor Envio com fallback mock) — público
      post 'frete', to: 'fretes#calcular'

      # Formulário de contato — público
      post 'contato', to: 'contatos#create'
 
      # Assistente de compras com IA (RAG) — público
      post 'assistente', to: 'assistentes#conversar'

        # Aplicar cupom de desconto — público
      post 'cupons/aplicar', to: 'cupons#aplicar'

       # DANFE em PDF (consulta pela chave de acesso)
      get 'danfe/:chave', to: 'danfes#show'

      resources :checkouts do
        member do
          post :cancelar       # Cancelar pedido pendente (somente o dono)
        end
        member do
          post :pix            # Regera o PIX de um pedido pendente (reabrir QR)
        end
        collection do
          post :webhook        # Webhook do Mercado Pago
          post :paypal_webhook # Webhook do PayPal
          post :confirmar        # Confirmação MP no retorno (verifica no MP)
          post :confirmar_paypal # Cria pedido + captura no PayPal (server-side)
        end
      end

      # Rota de backup do webhook do Mercado Pago
      post 'payments/webhook', to: 'checkouts#webhook'
    end
  end
end
