class AddNotaFiscalToOrders < ActiveRecord::Migration[7.0]
  def change
    add_column :orders, :nfe_chave_acesso, :string
    add_column :orders, :nfe_numero, :string
    add_column :orders, :nfe_protocolo, :string
    add_column :orders, :nfe_status, :string
    add_column :orders, :nfe_danfe_url, :string
    add_column :orders, :nfe_emitida_em, :datetime
  end
end
