# ⭐ LÓGICA: as 2 colunas que o Devise :lockable usa.
#    failed_attempts = contador de senhas erradas (ele incrementa sozinho)
#    locked_at       = quando a conta foi travada (fica NULL enquanto livre)
class AddLockableToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :failed_attempts, :integer, default: 0, null: false
    add_column :users, :locked_at,       :datetime
  end
end
