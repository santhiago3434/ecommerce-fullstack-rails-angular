require 'mercadopago'

class MercadoPagoService
  def initialize
    @sdk = Mercadopago::SDK.new(ENV.fetch('MP_ACCESS_TOKEN'))
  end

  def criar_preferencia(pedido)
    # 🔁 PADRÃO: pega a URL do front uma vez só, pra reusar nas back_urls e no teste de localhost
    frontend = ENV.fetch('FRONTEND_URL', 'http://localhost:4200')

    preference_data = {
      items: [
        {
          title: "Pedido ##{pedido.id} - ProwayComputers",
          unit_price: pedido.total.to_f,
          quantity: 1,
          currency_id: 'BRL'
        }
      ],
      back_urls: {
        success: "#{frontend}/sucesso",
        failure: "#{frontend}/erro",
        pending: "#{frontend}/pendente"
      }
    }

    # ⭐ LÓGICA: o MP recusa auto_return com URL localhost — só envia em URL pública (ngrok/produção)
    preference_data[:auto_return] = 'approved' unless frontend.include?('localhost')

    result = @sdk.preference.create(preference_data)

    if result[:status] == 201 || result[:status] == 200
      result[:response]['init_point']
    else
      raise "Erro ao criar preferência no Mercado Pago: #{result[:response]}"
    end
  end
end