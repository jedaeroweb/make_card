require "test_helper"

class WebpImageTest < ActiveSupport::TestCase
  test "올린 이미지와 모든 크기가 WebP 로 저장된다" do
    [CardPicture.new, create_card.add_block!("Gallery").blockable.gallery_pictures.build].each do |record|
      record.update!(picture: file_fixture("sample.png").open)
      picture = record.class.find(record.id).picture

      [picture, *picture.versions.values].each do |file|
        assert file.url.end_with?(".webp"), file.url
        assert_equal "WEBP", File.binread(file.path, 4, 8)
      end
    end
  end

  test "예전에 올린 이미지는 원래 주소로 나온다" do
    picture = CardPicture.create!
    picture.update_columns(picture: "photo.JPG")
    file = CardPicture.find(picture.id).picture

    assert_equal "/uploads/card_picture/#{picture.id}/photo.jpg", file.url
    assert_equal "/uploads/card_picture/#{picture.id}/large_thumb_photo.jpg", file.large_thumb.url
  end
end
