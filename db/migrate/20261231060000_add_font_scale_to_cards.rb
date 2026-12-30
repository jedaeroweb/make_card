class AddFontScaleToCards < ActiveRecord::Migration[8.1]
  def change
    # 카드 전체 글자 크기(%)
    add_column :cards, :font_scale, :integer, default: 100, null: false
  end
end
