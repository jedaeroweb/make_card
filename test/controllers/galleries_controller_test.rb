require "test_helper"

class GalleriesControllerTest < ActionDispatch::IntegrationTest
  test "갤러리가 두 개여도 올린 갤러리에만 들어간다" do
    card = create_card
    first = block_of(card, "Gallery").blockable
    second = card.add_block!("Gallery").blockable

    patch gallery_url(second),
         params: { gallery: { title: "우리 사진" }, gallery_pictures: [file_fixture_upload("sample.png", "image/png")] },
         headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal [0, 1], [first, second].map { |gallery| gallery.gallery_pictures.count }
    assert_turbo_stream action: "update", target: "pictures_list_gallery_#{second.id}"
    assert_turbo_stream action: "replace", target: "display_list_gallery_#{second.id}"
  end

  test "편집 목록과 카드에는 썸네일이 나오고 누르면 원본이 열린다" do
    card = create_card
    picture = block_of(card, "Gallery").blockable.gallery_pictures.create!(picture: file_fixture("sample.png").open).picture

    get edit_card_url(card)

    assert_select "#gallery_picture_#{picture.model.id} img[src=?]", picture.medium_thumb.url
    assert_select "#card_blocks .gallery-section a[href=?] img[src=?]", picture.url, picture.medium_thumb.url
  end

  test "여러 장 중 너무 큰 것만 빼고 올리면서 어느 파일인지 알려준다" do
    gallery = block_of(create_card, "Gallery").blockable
    small = file_fixture_upload("sample.png", "image/png")
    large = Rack::Test::UploadedFile.new(StringIO.new(small.read + "0" * 1000), "image/png", original_filename: "big.png")
    small.rewind

    with_image_limit(500) do
      patch gallery_url(gallery), params: { gallery: { title: "우리 사진" }, gallery_pictures: [small, large] },
           headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_equal 1, gallery.gallery_pictures.count
    assert_turbo_stream(action: "update", target: "form_errors_gallery_#{gallery.id}") do
      assert_select ".alert-danger", text: "big.png: 이미지 크기는 500B까지 올릴 수 있습니다"
    end
  end

  test "제목과 사진을 적용 버튼 하나로 함께 적용한다" do
    card = create_card
    gallery = block_of(card, "Gallery").blockable

    get edit_card_url(card)
    assert_select "form[action=?]", gallery_path(gallery) do
      assert_select "input[type=file]", 1
      assert_select "input[type=submit].btn-primary", 1
      assert_select "input[type=submit]", 1
    end

    patch gallery_url(gallery), params: { gallery: { title: "제목만" } }, as: :turbo_stream
    assert_response :success
    assert_equal "제목만", gallery.reload.title
    assert_turbo_stream action: "replace", target: "title_gallery_#{gallery.id}"
  end

  test "제목이 비어 있으면 이유를 알려주고 사진도 올리지 않는다" do
    gallery = block_of(create_card, "Gallery").blockable

    patch gallery_url(gallery),
          params: { gallery: { title: "" }, gallery_pictures: [file_fixture_upload("sample.png", "image/png")] },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :unprocessable_content
    assert_select "turbo-stream[target=?] .alert-danger", "form_errors_gallery_#{gallery.id}", text: /제목/
    assert_equal 0, gallery.gallery_pictures.count
  end

  test "적용하면 사진 설명을 바꾸고 삭제로 표시한 사진을 지운다" do
    gallery = block_of(create_card, "Gallery").blockable
    keep, remove = Array.new(2) { gallery.gallery_pictures.create!(picture: file_fixture("sample.png").open) }

    patch gallery_url(gallery),
          params: { gallery: { title: "사진" }, picture_alts: { keep.id => "돌잔치", remove.id => "" }, remove_picture_ids: [remove.id] },
          as: :turbo_stream

    assert_response :success
    assert_equal [[keep.id, "돌잔치"]], gallery.gallery_pictures.reload.pluck(:id, :alt)
    assert_not File.exist?(remove.picture.path)
    assert_turbo_stream(action: "replace", target: "display_list_gallery_#{gallery.id}") { assert_select "li", 1 }
  end

  test "제목이 틀리면 설명과 삭제도 적용하지 않고 다른 갤러리 사진은 건드리지 않는다" do
    card = create_card
    gallery = block_of(card, "Gallery").blockable
    other = card.add_block!("Gallery").blockable
    mine, theirs = [gallery, other].map { |owner| owner.gallery_pictures.create!(picture: file_fixture("sample.png").open, alt: "전") }

    patch gallery_url(gallery), params: { gallery: { title: "" }, picture_alts: { mine.id => "후" }, remove_picture_ids: [mine.id] }, as: :turbo_stream
    assert_response :unprocessable_content
    assert_equal "전", mine.reload.alt

    patch gallery_url(gallery), params: { gallery: { title: "사진" }, picture_alts: { theirs.id => "후" }, remove_picture_ids: [theirs.id] }, as: :turbo_stream
    assert_response :success
    assert_equal "전", theirs.reload.alt
  end

  test "아홉 장까지만 올릴 수 있고 넘으면 아무것도 적용하지 않고 알려준다" do
    gallery = block_of(create_card, "Gallery").blockable
    pictures = Array.new(8) { gallery.gallery_pictures.create!(picture: file_fixture("sample.png").open) }
    submit = lambda do |count, **extra|
      files = Array.new(count) { file_fixture_upload("sample.png", "image/png") }
      patch gallery_url(gallery), params: { gallery: { title: "새 제목" }, gallery_pictures: files, **extra },
                                  headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    submit.call(3)
    assert_response :unprocessable_content
    assert_select ".alert-danger", text: "사진은 갤러리 하나에 최대 9장까지 올릴 수 있습니다. 2장을 줄여주세요."
    assert_equal ["갤러리", 8], [gallery.reload.title, gallery.gallery_pictures.count]

    submit.call(3, remove_picture_ids: pictures.first(2).map(&:id))
    assert_response :success
    assert_equal 9, gallery.gallery_pictures.count
  end

  test "화면에 놓인 순서대로 새 사진과 기존 사진을 섞어 저장한다" do
    gallery = block_of(create_card, "Gallery").blockable
    first, second = Array.new(2) { gallery.gallery_pictures.create!(picture: file_fixture("sample.png").open) }
    good, last = Array.new(2) { |i| Rack::Test::UploadedFile.new(StringIO.new(file_fixture("sample.png").binread), "image/png", original_filename: "new#{i}.png") }
    bad = Rack::Test::UploadedFile.new(StringIO.new("x"), "image/png", original_filename: "bad.png")

    patch gallery_url(gallery),
          params: { gallery: { title: "사진" }, gallery_pictures: [good, bad, last], picture_order: ["new", second.id, "new", "new", first.id] },
          headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    names = gallery.gallery_pictures.reload.map { |picture| [first, second].index(picture) || picture.picture.identifier }
    assert_equal ["new0.webp", 1, "new1.webp", 0], names
    assert_turbo_stream(action: "replace", target: "display_list_gallery_#{gallery.id}") do
      assert_equal gallery.gallery_pictures.map { |picture| "display_gallery_picture_gallery_picture_#{picture.id}" }, css_select("li").map { |item| item["id"] }
    end
  end

  test "순서에 없는 사진은 뒤에 남고 다른 갤러리 번호는 무시한다" do
    card = create_card
    gallery = block_of(card, "Gallery").blockable
    pictures = Array.new(3) { gallery.gallery_pictures.create!(picture: file_fixture("sample.png").open) }
    other = card.add_block!("Gallery").blockable.gallery_pictures.create!(picture: file_fixture("sample.png").open)

    patch gallery_url(gallery), params: { gallery: { title: "사진" }, picture_order: [other.id, pictures[2].id] }, as: :turbo_stream

    assert_equal pictures.values_at(2, 0, 1), gallery.gallery_pictures.reload.to_a
    assert_equal 1, other.reload.position
  end
end
