class CreateCupons < ActiveRecord::Migration[7.0]
  def change
    create_table :cupons do |t|
      t.string :codigo
      t.string :tipo
      t.decimal :valor
      t.decimal :valor_minimo
      t.date :validade
      t.boolean :ativo
      t.integer :limite_uso
      t.integer :usos

      t.timestamps
    end
    add_index :cupons, :codigo, unique: true
  end
end
