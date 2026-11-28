module Api
  module V1
    # Valida um cupom de desconto contra o subtotal do carrinho.
    # Público: o cliente valida o cupom antes de finalizar (igual frete e assistente).
    class CuponsController < ApplicationController
      def aplicar
        resultado = AplicarCupomService.new(params[:codigo], params[:subtotal]).call
        status = resultado[:sucesso] ? :ok : :unprocessable_entity
        render json: resultado, status: status
      end
    end
  end
end
