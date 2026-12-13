// ⭐ LÓGICA: valida CPF de verdade (11 dígitos + 2 dígitos verificadores).
// Espelha o Cpf do backend (Ruby) — mesma regra nos dois lados.

/** Remove tudo que não for dígito. */
export function cpfDigitos(valor: string): string {
  return (valor || '').replace(/\D/g, '');
}

/** true se o CPF for estruturalmente válido. */
export function cpfValido(valor: string): boolean {
  const d = cpfDigitos(valor);
  if (d.length !== 11 || /^(\d)\1{10}$/.test(d)) return false; // tamanho + repetidos (000..., 111...)
  const nums = d.split('').map(Number);
  return nums[9] === dv(nums.slice(0, 9), 10) && nums[10] === dv(nums.slice(0, 10), 11);
}

// 🔁 PADRÃO: dígito verificador = soma ponderada, módulo 11.
function dv(numeros: number[], pesoInicial: number): number {
  const soma = numeros.reduce((acc, n, i) => acc + n * (pesoInicial - i), 0);
  const resto = soma % 11;
  return resto < 2 ? 0 : 11 - resto;
}

/** Máscara progressiva: 000.000.000-00 */
export function cpfMascara(valor: string): string {
  const d = cpfDigitos(valor).slice(0, 11);
  return d
    .replace(/^(\d{3})(\d)/, '$1.$2')
    .replace(/^(\d{3})\.(\d{3})(\d)/, '$1.$2.$3')
    .replace(/^(\d{3})\.(\d{3})\.(\d{3})(\d)/, '$1.$2.$3-$4');
}
