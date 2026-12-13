# ⭐ LÓGICA: guarda o "descritor" do rosto (128 números em JSON) na conta.
class AddFaceDescriptorToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :face_descriptor, :text
  end
end
