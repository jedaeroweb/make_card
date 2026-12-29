class AddMapsCountToCards < ActiveRecord::Migration[7.1]
  def up
    add_column :cards, :maps_count, :integer, default: 0, null: false

    execute <<~SQL
      UPDATE cards
      SET maps_count = (
        SELECT COUNT(*) FROM card_blocks
        WHERE card_blocks.card_id = cards.id AND card_blocks.blockable_type = 'Map'
      )
    SQL
  end

  def down
    remove_column :cards, :maps_count
  end
end
