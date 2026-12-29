# main_position: 메인 앞에 오는 마지막 블록의 position (0 이면 맨 위)
# main_hidden: 카드에 사용하지 않을(보이지 않을) 메인 항목. 쉼표로 구분
class AddMainPositionAndHiddenToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :main_position, :integer, default: 0, null: false
    add_column :cards, :main_hidden, :string
  end
end
