module Api
  module V1
    class ContatosController < ApplicationController
      # Contato é público (não exige login)
      def create
        dados = params.require(:contato).permit(:nome, :assunto, :email, :telefone, :mensagem)
        ContatoMailer.nova_mensagem(dados.to_h).deliver_now
        render json: { mensagem: 'Mensagem enviada com sucesso!' }, status: :ok
      rescue => e
        Rails.logger.error("Erro ao enviar contato: #{e.message}")
        render json: { erro: 'Não foi possível enviar a mensagem.' }, status: :unprocessable_entity
      end
    end
  end
end
