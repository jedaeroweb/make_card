# 카드 전체 배경색, 글자색, 글꼴. 비어 있으면 기본 모양
class AddCardStyleToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :background_color, :string
    add_column :cards, :text_color, :string
    add_column :cards, :font_family, :string
  end
end
