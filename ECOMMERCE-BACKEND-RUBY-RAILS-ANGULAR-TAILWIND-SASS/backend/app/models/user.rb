class User < ApplicationRecord
  # Estratégia de revogação de JWT baseada na coluna `jti`
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable,
         :lockable,                                    # 🔁 PADRÃO: trava após X tentativas erradas
         :jwt_authenticatable, jwt_revocation_strategy: self

  has_many :orders, dependent: :nullify
  has_many :webauthn_credentials, dependent: :destroy   # ⭐ passkeys do usuário

  # ⭐ LÓGICA: força da senha — 8+ caracteres, 1 maiúscula, 1 número e 1 especial.
  # O :validatable do Devise já valida o EMAIL (formato + unicidade) e exige senha;
  # aqui só reforçamos a FORÇA. if: roda só quando há senha nova (cadastro/troca),
  # então editar o usuário sem mexer na senha não quebra.
  validates :password,
            length: { minimum: 8, message: 'deve ter ao menos 8 caracteres' },
            format: {
              with: /\A(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).+\z/,
              message: 'precisa de 1 maiúscula, 1 número e 1 caractere especial'
            },
            if: -> { password.present? }
end
