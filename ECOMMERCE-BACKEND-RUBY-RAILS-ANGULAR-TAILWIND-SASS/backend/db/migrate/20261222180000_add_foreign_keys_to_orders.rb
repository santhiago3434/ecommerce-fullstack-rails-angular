class AddForeignKeysToOrders < ActiveRecord::Migration[7.0]
  def up
    execute <<~SQL
      UPDATE orders
         SET user_id = NULL
       WHERE user_id IS NOT NULL
         AND user_id NOT IN (SELECT id FROM users);
    SQL

    unless foreign_key_exists?(:orders, :users)
      add_foreign_key :orders, :users, column: :user_id
    end
  end

  def down
    remove_foreign_key :orders, :users if foreign_key_exists?(:orders, :users)
  end
end
