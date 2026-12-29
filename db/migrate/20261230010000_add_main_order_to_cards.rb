# "메인" 항목(제목, 행사 일시, 행사장명, 주소)의 순서. 쉼표로 구분하고, 비어 있으면 기본 순서
class AddMainOrderToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :main_order, :string
  end
end
