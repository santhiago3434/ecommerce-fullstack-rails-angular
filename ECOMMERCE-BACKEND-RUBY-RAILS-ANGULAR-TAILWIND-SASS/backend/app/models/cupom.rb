class Cupom < ApplicationRecord
  # O Rails pluralizaria "Cupom" como "cupoms". Nossa tabela é "cupons",
  # então apontamos explicitamente aqui.
  self.table_name = "cupons"

  TIPOS = %w[percentual fixo].freeze

  validates :codigo, presence: true, uniqueness: { case_sensitive: false }
  validates :tipo, presence: true, inclusion: { in: TIPOS }
  validates :valor, presence: true, numericality: { greater_than: 0 }
  validates :valor_minimo, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  # Normaliza o código para MAIÚSCULO sempre (desconto10 == DESCONTO10).
  before_validation { self.codigo = codigo.to_s.strip.upcase }

  # Cupons válidos: ativos e dentro da validade.
  scope :validos, -> { where(ativo: true).where("validade IS NULL OR validade >= ?", Date.current) }

  # Pode ser usado hoje? (ativo + dentro da validade + dentro do limite de uso)
  def utilizavel?
    ativo? &&
      (validade.nil? || validade >= Date.current) &&
      (limite_uso.nil? || usos.to_i < limite_uso)
  end

  # Calcula o desconto em reais sobre um subtotal, respeitando o valor mínimo.
  def desconto_para(subtotal)
    subtotal = subtotal.to_f
    return 0.0 if subtotal < valor_minimo.to_f

    bruto = tipo == "percentual" ? subtotal * (valor.to_f / 100.0) : valor.to_f
    # Nunca descontar mais que o próprio subtotal (evita total negativo).
    [bruto, subtotal].min.round(2)
  end
end
