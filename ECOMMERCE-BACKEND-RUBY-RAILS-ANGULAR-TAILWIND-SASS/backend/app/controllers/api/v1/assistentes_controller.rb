module Api
  module V1
    # Assistente de compras com IA (RAG). Público — funciona antes do login,
    # igual ao cálculo de frete.
    class AssistentesController < ApplicationController
      def conversar
        mensagem = params[:mensagem].to_s
        resultado = AssistenteService.new.responder(mensagem)
        render json: resultado, status: :ok
      end
    end
  end
end
