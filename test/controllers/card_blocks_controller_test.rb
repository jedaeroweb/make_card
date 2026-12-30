require "test_helper"

class CardBlocksControllerTest < ActionDispatch::IntegrationTest
  setup { @card = create_card }

  CardBlock::TYPES.each do |type|
    test "#{type} 요소를 추가하면 섹션과 미리보기에 함께 붙는다" do
      assert_difference("@card.card_blocks.count") do
        post card_card_blocks_url(@card), params: { blockable_type: type }, as: :turbo_stream
      end

      block = @card.card_blocks.reload.last
      assert_equal type, block.blockable_type
      assert_equal block.id, section_ids(@card).last
      assert_turbo_stream(action: "append", target: "block_forms") { assert_select "[data-block-id=?]", block.id.to_s }
      assert_turbo_stream(action: "append", target: "card_blocks") { assert_select "#preview_card_block_#{block.id}" }
    end
  end

  test "모르는 종류는 추가하지 않는다" do
    assert_no_difference("CardBlock.count") do
      post card_card_blocks_url(@card), params: { blockable_type: "User" }, as: :turbo_stream
    end

    assert_response :unprocessable_content
  end

  test "섹션을 지우면 내용과 올린 이미지 파일도 지워진다" do
    block = block_of(@card, "Gallery")
    picture = block.blockable.gallery_pictures.create!(picture: file_fixture("sample.png").open)
    path = picture.picture.path
    assert File.exist?(path)

    assert_difference(["CardBlock.count", "Gallery.count", "GalleryPicture.count"], -1) do
      delete card_block_url(block), as: :turbo_stream
    end

    assert_not File.exist?(path)
    assert_turbo_stream action: "remove", target: "item_card_block_#{block.id}"
    assert_turbo_stream action: "remove", target: "preview_card_block_#{block.id}"
  end

  test "비사용으로 바꾸면 미리보기에서 숨기고 다시 켜면 보인다" do
    block = block_of(@card, "Notice")

    patch card_block_url(block), params: { enabled: false }, as: :turbo_stream
    assert_not block.reload.enabled?
    assert_select ".card-section", 0

    patch card_block_url(block), params: { enabled: true }, as: :turbo_stream
    assert block.reload.enabled?
    assert_select ".card-section", 1
  end

  test "공통값과 같은 여백은 저장하지 않고 다르게 정한 0은 저장한다" do
    @card.update!(section_spacing: { "margin_top" => 20, "padding_top" => 10 })
    block = block_of(@card, "Map")
    patch spacing_card_block_url(block), params: { margin_top: 20, padding_top: 0, margin_left: 0 }

    assert_equal({ "padding_top" => 0 }, block.reload.spacing)
  end

  test "여백은 다른 섹션에 영향 없이 저장된다" do
    block = block_of(@card, "Map")
    patch spacing_card_block_url(block), params: { padding_top: 40, padding_left: 999 }

    assert_response :no_content
    assert_equal({ "padding_top" => 40, "padding_left" => 60 }, block.reload.spacing)
    assert_equal({}, block_of(@card, "Notice").spacing)
  end
end
