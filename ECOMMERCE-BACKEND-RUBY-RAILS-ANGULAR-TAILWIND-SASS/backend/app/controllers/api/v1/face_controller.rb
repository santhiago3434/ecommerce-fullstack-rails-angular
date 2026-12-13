# frozen_string_literal: true
# ════════════════════════════════════════════════════════════════
#  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = boilerplate
# ════════════════════════════════════════════════════════════════
# Reconhecimento facial (POC). O rosto vira um "descritor" de 128
# números no navegador; aqui a gente só guarda e compara.
module Api
  module V1
    class FaceController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action :authenticate_user!, only: [:enroll]

      # ⭐ distância máxima pra considerar "mesma pessoa". Menor = mais rígido.
      #    face-api sugere ~0.6. Dá pra ajustar via FACE_THRESHOLD no .env.
      LIMIAR = ENV.fetch('FACE_THRESHOLD', '0.6').to_f

      # POST /api/v1/face/enroll  (logado) — salva o rosto do usuário
      def enroll
        desc = Array(params[:descriptor]).map(&:to_f)
        return render json: { error: 'Rosto inválido.' }, status: :unprocessable_entity if desc.length != 128

        # ⭐ DEDUP 1:N — esse rosto JÁ pertence a OUTRA conta?
        #    Compara o rosto novo com o de todos os OUTROS usuários que já têm
        #    rosto salvo. O `where.not(id: current_user.id)` deixa você ATUALIZAR
        #    o seu próprio rosto, mas impede cadastrar um rosto que já é de
        #    outra pessoa (evita 1 pessoa abrir várias contas = antifraude).
        #    Obs.: é um loop O(N) — ok pra POC. Em produção usa-se banco
        #    vetorial (pgvector/FAISS) pra buscar o "vizinho mais próximo" em escala.
        dono = User.where.not(id: current_user.id)
                   .where.not(face_descriptor: [nil, ''])
                   .find do |u|
                     outro = (JSON.parse(u.face_descriptor) rescue nil)
                     outro && outro.length == 128 && distancia_euclidiana(outro, desc) <= LIMIAR
                   end
        if dono
          return render json: { error: 'Este rosto já está cadastrado em outra conta.' }, status: :conflict
        end

        current_user.update!(face_descriptor: desc.to_json) # 🔁 guarda os 128 números como JSON
        render json: { message: 'Rosto cadastrado com sucesso.' }, status: :ok
      end

      # POST /api/v1/face/login  (público) — compara o rosto e loga/destrava
      def login
        user = User.find_by(email: params[:email].to_s.downcase.strip)
        if user.nil? || user.face_descriptor.blank?
        return render json: { error: 'Esta conta não possui cadastro recente de rosto.' }, status: :not_found

        end
       
        enviado = Array(params[:descriptor]).map(&:to_f)
        return render json: { error: 'Rosto inválido.' }, status: :unprocessable_entity if enviado.length != 128

        salvo = JSON.parse(user.face_descriptor)
        dist  = distancia_euclidiana(salvo, enviado)

        # ⭐ longe demais do rosto salvo => não é a pessoa
        return render json: { error: 'Rosto não reconhecido.' }, status: :unauthorized if dist > LIMIAR

        user.unlock_access! if user.access_locked? # 🔁 bônus: se estava travada, destrava
        token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil) # ⭐ emite o JWT (login)
        response.set_header('Authorization', "Bearer #{token}")

        render json: {
          message: 'Login por reconhecimento facial realizado.',
          distancia: dist.round(3),
          user: { id: user.id, email: user.email, name: user.name }
        }, status: :ok
      end

      private

      # ⭐ distância euclidiana entre dois vetores de 128 números.
      # Quanto MENOR, mais parecidos os rostos; < LIMIAR = mesma pessoa.
      def distancia_euclidiana(a, b)
        Math.sqrt(a.each_index.sum { |i| (a[i].to_f - b[i].to_f)**2 })
      end
    end
  end
end
