require "test_helper"

class CardPictureTest < ActiveSupport::TestCase
  test "빈 채로 만들 수 있지만 저장할 때는 이미지가 필요하다" do
    picture = CardPicture.create!

    assert_not picture.update(alt: "설명")
    assert picture.errors.key?(:picture)
  end

  test "설명은 없어도 되고 100자까지 쓸 수 있다" do
    picture = CardPicture.create!

    assert picture.update(picture: file_fixture("sample.png").open)
    assert picture.update(alt: "가" * 100)
    assert_not picture.update(alt: "가" * 101)
  end
end
