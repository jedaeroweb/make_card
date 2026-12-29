class AddMainEnabledToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :main_enabled, :boolean, default: true, null: false
  end
end
