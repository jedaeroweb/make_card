# 카드 영역별 여백(px). {"margin_top": 10, "padding_left": 5} 처럼 0이 아닌 값만 담는다
class AddSpacingToCardSections < ActiveRecord::Migration[8.1]
  def change
    add_column :card_blocks, :spacing, :json, default: {}, null: false
    add_column :cards, :main_spacing, :json, default: {}, null: false
  end
end
