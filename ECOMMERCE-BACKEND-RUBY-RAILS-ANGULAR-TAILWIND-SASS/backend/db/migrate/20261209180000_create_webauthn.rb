# ⭐ LÓGICA: cria onde as passkeys vão morar.
class CreateWebauthn < ActiveRecord::Migration[7.0]
  def change
    # Duas colunas no usuário:
    #  webauthn_id        -> "apelido" aleatório e FIXO do usuário no padrão WebAuthn
    #                        (não é o id do banco; o navegador usa como handle)
    #  webauthn_challenge -> desafio TEMPORÁRIO: nasce ao pedir options, some após verificar
    add_column :users, :webauthn_id, :string
    add_column :users, :webauthn_challenge, :string

    # Cada passkey registrado = 1 linha (um usuário pode ter vários aparelhos)
    create_table :webauthn_credentials do |t|
      t.references :user, null: false, foreign_key: true
      t.string :external_id, null: false              # ⭐ id público do credential (base64url)
      t.string :public_key,  null: false              # ⭐ chave pública do aparelho (a privada nunca sai dele)
      t.string :nickname                               # 🔁 "Windows Hello", "iPhone"...
      t.bigint :sign_count, null: false, default: 0    # 🔁 contador anti-clonagem
      t.timestamps
    end
    add_index :webauthn_credentials, :external_id, unique: true
  end
end
