# ============================================================================
# AplicarCupomService — valida um código de cupom contra um subtotal e devolve
# um resultado padronizado (desconto + total final) com a mensagem certa.
#
# Centraliza TODAS as regras num lugar só: existe? está ativo? expirou?
# bateu o valor mínimo? passou do limite de uso? — assim nem o controller
# nem a view precisam conhecer essas regras. Padrão Service Object.
# ============================================================================
class AplicarCupomService
  def initialize(codigo, subtotal)
    @codigo   = codigo.to_s.strip.upcase
    @subtotal = subtotal.to_f
  end

  def call
   # aplicar_cupom_service.rb (linha 16-18) — o ponto que o log apontou
  cupom = Cupom.find_by("UPPER(codigo) = ?", @codigo)
  return falha("Cupom não encontrado.") if cupom.nil?   # ← cai aqui → 422

    return falha("Cupom não encontrado.")      if cupom.nil?
    return falha("Cupom expirado ou inativo.") unless cupom.utilizavel?
    if @subtotal < cupom.valor_minimo.to_f
      return falha("Este cupom vale para pedidos acima de R$ #{format('%.2f', cupom.valor_minimo)}.")
    end

    desconto = cupom.desconto_para(@subtotal)
    total    = (@subtotal - desconto).round(2)

    {
      sucesso:  true,
      codigo:   cupom.codigo,
      desconto: desconto,
      subtotal: @subtotal.round(2),
      total:    total,
      mensagem: "Cupom aplicado! Você economizou R$ #{format('%.2f', desconto)}."
    }
  end

  private

  def falha(mensagem)
    {
      sucesso:  false,
      desconto: 0.0,
      subtotal: @subtotal.round(2),
      total:    @subtotal.round(2),
      mensagem: mensagem
    }
  end
end
