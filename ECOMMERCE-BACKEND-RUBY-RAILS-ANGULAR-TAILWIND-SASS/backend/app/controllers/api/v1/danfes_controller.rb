# ════════════════════════════════════════════════════════════════════════
# LEGENDA:  ⭐ LÓGICA = leia com atenção   |   🔁 PADRÃO = bata o olho e siga
# ════════════════════════════════════════════════════════════════════════
module Api
  module V1
    # Gera e devolve o PDF da DANFE de um pedido, localizado pela chave de acesso.
    # Público (consulta por chave, como no portal da SEFAZ). A chave tem 44 dígitos,
    # então funciona como um "token" difícil de adivinhar.
    class DanfesController < ApplicationController
      # 🔁 PADRÃO — controller magro: pega param → busca → chama service → devolve.
      #    (é a MESMA forma do CuponsController, ContatosController... depois do 3º
      #     você reconhece de olhos fechados e nem precisa reler.)
      def show
        chave  = params[:chave].to_s.gsub(/\D/, "")       # 🔁 pega o parâmetro da URL
        pedido = Order.find_by(nfe_chave_acesso: chave)   # 🔁 busca o pedido pela chave

        if pedido.nil?                                     # 🔁 não achou → 404
          return render json: { erro: "NF-e não encontrada." }, status: :not_found
        end

        pdf = DanfeService.new(pedido).gerar              # ⭐ A ÚNICA linha que importa:
                                                          #    delega a geração ao service
        send_data pdf,                                    # 🔁 manda o arquivo pro navegador
                  filename: "DANFE-#{chave}.pdf",
                  type: "application/pdf",
                  disposition: "inline"
      rescue => e                                         # 🔁 deu ruim → loga e responde erro
        Rails.logger.error("[DanfesController] erro ao gerar DANFE: #{e.message}")
        render json: { erro: "Não foi possível gerar a DANFE." }, status: :unprocessable_entity
      end
    end
  end
end
