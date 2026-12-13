# frozen_string_literal: true

# ⭐ LÓGICA: valida CPF de verdade — 11 dígitos + os 2 dígitos verificadores
# do algoritmo oficial. Mesmo cálculo usado no TripBus (padrão do portfólio).
# Uso: Cpf.valido?("529.982.247-25") => true ; Cpf.digitos("...") => só números.
class Cpf
  # 🔁 PADRÃO: tira pontuação, sobra só dígito.
  def self.digitos(valor)
    valor.to_s.gsub(/\D/, '')
  end

  def self.valido?(valor)
    d = digitos(valor)
    # rejeita tamanho errado e sequências repetidas (000..., 111..., ...)
    return false if d.length != 11 || d.chars.uniq.length == 1

    nums = d.chars.map(&:to_i)
    nums[9] == dv(nums[0..8], 10) && nums[10] == dv(nums[0..9], 11)
  end

  # ⭐ dígito verificador: soma ponderada (peso decrescente) e módulo 11.
  def self.dv(numeros, peso_inicial)
    soma = numeros.each_with_index.sum { |n, i| n * (peso_inicial - i) }
    resto = soma % 11
    resto < 2 ? 0 : 11 - resto
  end
end
