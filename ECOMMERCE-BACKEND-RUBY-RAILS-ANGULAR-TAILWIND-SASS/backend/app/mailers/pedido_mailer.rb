class PedidoMailer < ApplicationMailer
  default from: 'contato@prowaycomputers.com'

  def confirmacao_pagamento(pedido)
    @pedido = pedido

    # Se a NF-e foi emitida: monta o link real e ANEXA o PDF da DANFE (aparece no Mailtrap).
    if @pedido.nfe_chave_acesso.present?
      base = ENV["FRONTEND_URL"].presence || "http://localhost:4200"
      @danfe_url = "#{base}/api/danfe/#{@pedido.nfe_chave_acesso}"
      attachments["DANFE-#{@pedido.nfe_chave_acesso}.pdf"] = DanfeService.new(@pedido).gerar
    end

    # O e-mail vai para o endereço que está salvo no banco de dados
    mail(to: @pedido.emailCliente, subject: "Pagamento Confirmado - Pedido ##{@pedido.id}")
  end
end