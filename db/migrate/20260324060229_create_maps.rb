class CreateMaps < ActiveRecord::Migration[7.1]
  def change
    create_table :maps do |t|
      t.string :title
      t.integer :height
      t.integer :level
      t.decimal :latitude, precision: 10, scale: 6
      t.decimal :longitude, precision: 10, scale: 6
      t.boolean :hidden, null: false, default: true
      t.boolean :enable, null: false, default: true
      t.timestamps
      # 지도 아래에 카카오, 네이버, 구글, 애플 지도로 여는 버튼을 보일지
      t.boolean :kakao_link, null: false, default: false
      t.boolean :naver_link, null: false, default: false
      t.boolean :google_link, null: false, default: false
      t.boolean :apple_link, null: false, default: false
    end
  end
end
