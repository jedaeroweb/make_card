class AddPositionToGalleryPictures < ActiveRecord::Migration[8.1]
  def up
    add_column :gallery_pictures, :position, :integer, default: 0, null: false
    # 지금까지는 올린 순서대로 나왔다
    execute "UPDATE gallery_pictures SET position = id"
  end

  def down
    remove_column :gallery_pictures, :position
  end
end
