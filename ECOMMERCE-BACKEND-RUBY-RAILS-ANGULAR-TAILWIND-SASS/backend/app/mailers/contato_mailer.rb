class ContatoMailer < ApplicationMailer
  def nova_mensagem(dados)
    @dados = dados
    mail(
      to: ENV.fetch('CONTATO_DESTINO', 'vendas@prowaycomputers.local'),
      reply_to: dados[:email],
      subject: "Novo contato: #{dados[:assunto]}"
    )
  end
end
