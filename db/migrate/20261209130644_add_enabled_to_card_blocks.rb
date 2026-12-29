class AddEnabledToCardBlocks < ActiveRecord::Migration[7.1]
  def change
    add_column :card_blocks, :enabled, :boolean, default: true, null: false
  end
end
