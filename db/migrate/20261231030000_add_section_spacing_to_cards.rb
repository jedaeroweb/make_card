# 모든 영역에 공통으로 쓰는 여백(px). 영역의 spacing 에 같은 키가 있으면 그 값이 우선한다
class AddSectionSpacingToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :section_spacing, :json, default: {}, null: false
  end
end
