# frozen_string_literal: true
# ════════════════════════════════════════════════════════════════
#  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = boilerplate
# ════════════════════════════════════════════════════════════════
# WebAuthn (passkey): cadastrar dispositivo (logado) e desbloquear
# a conta travada (público). Cada fluxo tem 2 passos:
#   1) options -> servidor cria um DESAFIO e manda pro navegador
#   2) verify  -> navegador devolve a resposta ASSINADA pelo aparelho
# O desafio mora em users.webauthn_challenge entre os 2 passos.
module Api
  module V1
    class WebauthnController < ApplicationController
      skip_before_action :verify_authenticity_token
      # 🔁 cadastro exige login; desbloqueio é público (conta travada, sem token)
      before_action :authenticate_user!, only: %i[register_options register_verify]

      # ── CADASTRO (usuário logado) ───────────────────────────────

      # POST /api/v1/webauthn/register/options
      def register_options
        # ⭐ handle fixo e aleatório do usuário no padrão WebAuthn (gera na 1ª vez)
        current_user.update!(webauthn_id: current_user.webauthn_id || WebAuthn.generate_user_id)

        options = WebAuthn::Credential.options_for_create(
          user: { id: current_user.webauthn_id, name: current_user.email, display_name: current_user.name },
          exclude: current_user.webauthn_credentials.pluck(:external_id), # 🔁 não registrar o mesmo aparelho 2x
          authenticator_selection: { user_verification: 'preferred', resident_key: 'preferred' }
        )

        current_user.update!(webauthn_challenge: options.challenge) # ⭐ guarda o desafio pro verify
        render json: options
      end

      # POST /api/v1/webauthn/register/verify
      def register_verify
        webauthn_credential = WebAuthn::Credential.from_create(credential_param)
        webauthn_credential.verify(current_user.webauthn_challenge) # ⭐ confere assinatura + desafio

        current_user.webauthn_credentials.create!(
          external_id: webauthn_credential.id,
          public_key:  webauthn_credential.public_key,
          sign_count:  webauthn_credential.sign_count,
          nickname:    params[:nickname].presence || 'Meu dispositivo'
        )
        current_user.update!(webauthn_challenge: nil) # 🔁 desafio usado, limpa
        render json: { message: 'Dispositivo cadastrado com sucesso.' }, status: :ok
      rescue WebAuthn::Error => e
        render json: { error: "Não deu pra cadastrar: #{e.message}" }, status: :unprocessable_entity
      end

      # ── DESBLOQUEIO (público — a conta está travada) ────────────

      # POST /api/v1/webauthn/unlock/options
      def unlock_options
        user = User.find_by(email: email_param)
        # ⭐ sem usuário OU sem passkey => não dá pra desbloquear por aqui
        if user.nil? || user.webauthn_credentials.empty?
          return render json: { error: 'Nenhum dispositivo cadastrado para este e-mail.' }, status: :not_found
        end

        options = WebAuthn::Credential.options_for_get(
          allow: user.webauthn_credentials.pluck(:external_id),
          user_verification: 'preferred'
        )
        user.update!(webauthn_challenge: options.challenge)
        render json: options
      end

      # POST /api/v1/webauthn/unlock/verify
      def unlock_verify
        user = User.find_by(email: email_param)
        return render json: { error: 'Nenhum dispositivo cadastrado para este e-mail.' }, status: :not_found if user.nil?

        webauthn_credential = WebAuthn::Credential.from_get(credential_param)
        stored = user.webauthn_credentials.find_by!(external_id: webauthn_credential.id) # 🔁 acha o aparelho

        # ⭐ confere assinatura contra a chave pública guardada + o desafio
        webauthn_credential.verify(
          user.webauthn_challenge,
          public_key: stored.public_key,
          sign_count: stored.sign_count
        )
        stored.update!(sign_count: webauthn_credential.sign_count) # 🔁 anti-clonagem
        user.update!(webauthn_challenge: nil)

        user.unlock_access! # ⭐⭐ Devise lockable: ZERA failed_attempts e locked_at -> conta liberada

        render json: { message: 'Conta desbloqueada! Faça login novamente.' }, status: :ok
      rescue WebAuthn::Error, ActiveRecord::RecordNotFound => e
        render json: { error: "Falha no desbloqueio: #{e.message}" }, status: :unprocessable_entity
      end

      # ── LOGIN SEM SENHA (passwordless) — público ───────────

      # POST /api/v1/webauthn/login/options
      def login_options
        user = User.find_by(email: email_param)
        if user.nil? || user.webauthn_credentials.empty?
          return render json: { error: 'Nenhum dispositivo cadastrado para este e-mail.' }, status: :not_found
        end
        options = WebAuthn::Credential.options_for_get(
          allow: user.webauthn_credentials.pluck(:external_id),
          user_verification: 'preferred'
        )
        user.update!(webauthn_challenge: options.challenge)
        render json: options
      end

      # POST /api/v1/webauthn/login/verify
      def login_verify
        user = User.find_by(email: email_param)
        return render json: { error: 'Usuario nao encontrado.' }, status: :not_found if user.nil?

        webauthn_credential = WebAuthn::Credential.from_get(credential_param)
        stored = user.webauthn_credentials.find_by!(external_id: webauthn_credential.id)

        # ⭐ confere assinatura contra a chave publica guardada + o desafio
        webauthn_credential.verify(
          user.webauthn_challenge,
          public_key: stored.public_key,
          sign_count: stored.sign_count
        )
        stored.update!(sign_count: webauthn_credential.sign_count)
        user.update!(webauthn_challenge: nil)
        user.unlock_access! if user.access_locked? # 🔁 bonus: se estava travada, destrava junto

        # ⭐⭐ emite o MESMO cracha (JWT) do login normal -> login SEM senha
        token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
        response.set_header('Authorization', "Bearer #{token}")

        render json: {
          message: 'Login por biometria realizado com sucesso.',
          user: { id: user.id, email: user.email, name: user.name }
        }, status: :ok
      rescue WebAuthn::Error, ActiveRecord::RecordNotFound => e
        render json: { error: "Falha no login por biometria: #{e.message}" }, status: :unprocessable_entity
      end

      private

      # 🔁 o navegador manda o credential; permit! porque o conteúdo é
      #    verificado por assinatura (não vai direto pra nenhum model).
      def credential_param
        params.require(:credential).permit!.to_h
      end

      def email_param
        params[:email].to_s.downcase.strip
      end
    end
  end
end
