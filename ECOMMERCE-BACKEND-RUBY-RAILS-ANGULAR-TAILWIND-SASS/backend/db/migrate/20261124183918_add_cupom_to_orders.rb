class AddCupomToOrders < ActiveRecord::Migration[7.0]
  def change
    add_column :orders, :cupom_codigo, :string
    add_column :orders, :desconto, :decimal
  end
end
