class CreateCardPictures < ActiveRecord::Migration[7.1]
  def change
    create_table :card_pictures do |t|
      t.string :picture # 사진을 올리기 전에도 빈 블록을 만든다
      t.string :alt
      t.boolean :enable, null: false, default: true
      t.timestamps null: false
    end
  end
end
