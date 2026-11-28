# ============================================================================
# ConfirmarPagamentoService — orquestra a confirmação de pagamento de um pedido.
#
# Centraliza num ÚNICO lugar o que antes se repetia em 4 rotas de checkout:
#   1) marca o pedido como "pago" (idempotente: não refaz se já estiver pago)
#   2) emite a NF-e (via NotaFiscalService) e guarda os dados no pedido
#   3) dispara o e-mail de confirmação
#
# Padrão Service Object: a regra de negócio sai do controller e do model.
# É uma chamada EXPLÍCITA (não um callback escondido) — fácil de testar,
# de ler e de controlar QUANDO roda. Essa é a versão "sênior" da solução.
# ============================================================================
class ConfirmarPagamentoService
  def initialize(pedido)
    @pedido = pedido
  end

  # Confirma o pagamento. Retorna true se confirmou agora,
  # false se o pedido for inválido ou já estava pago (idempotência).
  def call
    return false if @pedido.blank? || @pedido.status == "pago"

    @pedido.update(status: "pago")
    emitir_nota_fiscal
    enviar_email
    true
  end

  private

  # Emite a NF-e e salva no pedido. Falha aqui NÃO derruba a confirmação:
  # o pagamento continua válido mesmo que a nota não saia.
  def emitir_nota_fiscal
    nota = NotaFiscalService.new(@pedido).emitir
    return unless nota[:sucesso]

    # update_columns: grava direto, sem validações/callbacks (grava só a nota).
    @pedido.update_columns(
      nfe_chave_acesso: nota[:chave_acesso],
      nfe_numero:       nota[:numero],
      nfe_protocolo:    nota[:protocolo],
      nfe_status:       nota[:status],
      nfe_danfe_url:    nota[:danfe_url],
      nfe_emitida_em:   nota[:emitida_em]
    )
  rescue => e
    Rails.logger.error("[ConfirmarPagamento] falha ao emitir NF-e do pedido ##{@pedido.id}: #{e.message}")
  end

  def enviar_email
    PedidoMailer.confirmacao_pagamento(@pedido).deliver_later
  rescue => e
    Rails.logger.error("[ConfirmarPagamento] falha ao enviar e-mail do pedido ##{@pedido.id}: #{e.message}")
  end
end
