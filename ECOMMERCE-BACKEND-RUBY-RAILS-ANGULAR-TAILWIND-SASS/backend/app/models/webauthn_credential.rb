# 🔁 PADRÃO: um passkey pertence a um usuário.
class WebauthnCredential < ApplicationRecord
  belongs_to :user
end
