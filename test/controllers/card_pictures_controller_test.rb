require "test_helper"

class CardPicturesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @card = create_card
    @block = block_of(@card, "CardPicture")
    @picture = @block.blockable
    @preview = "preview_card_block_#{@block.id}"
  end

  test "설명 없이 올리면 미리보기에 사진만 나온다" do
    upload

    assert_response :success
    assert_turbo_stream(action: "replace", target: @preview) do
      assert_select ".picture-section img", 1
      assert_select ".picture-caption", 0
    end
  end

  test "설명을 넣으면 사진 아래에 글자 그대로 나온다" do
    upload alt: "우리 <b>사진</b>"

    assert_turbo_stream(action: "replace", target: @preview) do
      assert_select ".picture-caption", text: "우리 <b>사진</b>"
      assert_select ".picture-caption b", 0
    end
  end

  test "이미지 없이 저장하면 오류를 보여주고 미리보기는 그대로 둔다" do
    patch card_card_picture_url(@card, @picture), params: { card_picture: { alt: "설명" } }, as: :turbo_stream

    assert_response :unprocessable_content
    assert_select ".alert-danger"
    assert_select "turbo-stream[target=?]", @preview, 0
  end

  test "10MB까지 올릴 수 있고 넘으면 크기 안내만 보여준다" do
    assert_equal 10.megabytes, @picture.picture.size_range.max

    with_image_limit(100) { upload }

    assert_response :unprocessable_content
    assert_equal ["이미지 크기는 100B까지 올릴 수 있습니다"], css_select(".alert-danger li").map { |item| item.text.strip }
    assert @picture.reload.picture.blank?
  end

  test "이미지가 아닌 파일은 이유를 알려준다" do
    file = Rack::Test::UploadedFile.new(StringIO.new("not an image"), "image/png", original_filename: "x.png")
    patch card_card_picture_url(@card, @picture), params: { card_picture: { picture: file } },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_content
    assert_select ".alert-danger li", text: /이미지 파일인지 확인해주세요/
  end

  test "삭제로 표시하고 적용하면 이미지만 지우고 영역은 제자리에 남는다" do
    upload
    path = @picture.reload.picture.path
    assert File.exist?(path)

    assert_no_difference("CardBlock.count") { apply remove_picture: "1" }

    assert_response :success
    assert_not File.exist?(path)
    assert @picture.reload.picture.blank?
    assert_turbo_stream(action: "replace", target: @preview) { assert_select ".picture-empty" }
  end

  test "삭제로 표시하고 새 이미지를 고르면 새 이미지로 바꾼다" do
    upload
    upload remove_picture: "1"

    assert_response :success
    assert File.exist?(@picture.reload.picture.path)
  end

  test "저장에 실패하면 삭제하지 않고 이유만 알려 줘 고른 사진과 삭제 표시가 화면에 남는다" do
    upload
    apply remove_picture: "1", alt: "가" * 101

    assert_response :unprocessable_content
    assert File.exist?(@picture.reload.picture.path)
    assert_equal ["form_errors_card_picture_#{@picture.id}"], css_select("turbo-stream").map { |stream| stream["target"] }
  end

  test "고른 사진은 적용하기 전까지 사진 영역에만 보여 줄 자리가 있다" do
    get edit_card_url(@card)

    assert_select "#form_wrapper_card_picture_#{@picture.id} form[data-controller=picture-upload]" do
      assert_select "[data-picture-upload-target=pending][hidden] button", text: "선택 취소"
      assert_select "input[type=file][data-action*='picture-upload#pick']", 1
    end
  end

  private

  def apply(**attributes)
    patch card_card_picture_url(@card, @picture), params: { card_picture: attributes },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }
  end

  def upload(alt: "", **attributes)
    apply(alt: alt, picture: file_fixture_upload("sample.png", "image/png"), **attributes)
  end
end
