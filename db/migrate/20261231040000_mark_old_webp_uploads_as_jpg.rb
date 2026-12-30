# 예전에는 .webp 를 올려도 .jpg 로 바꿔 저장하면서 이름만 .webp 로 남겼다.
# 이제 .webp 는 실제 WebP 파일을 뜻하므로, 예전 이미지의 이름을 실제 파일에 맞춘다
class MarkOldWebpUploadsAsJpg < ActiveRecord::Migration[8.1]
  def up
    %w[card_pictures gallery_pictures].each do |table|
      execute "UPDATE #{table} SET picture = substr(picture, 1, length(picture) - 5) || '.jpg' WHERE lower(picture) LIKE '%.webp'"
    end
  end

  def down
  end
end
