require "test_helper"

class CardsControllerTest < ActionDispatch::IntegrationTest
  setup { @card = create_card }

  test "지난 일시로 카드를 만들면 편집 화면으로 간다" do
    assert_difference("Card.count") do
      post cards_url, params: { card: { title: "지난 행사", event_time: "2020-01-01T12:00", place: "", zipcode: "", address: "" } }
    end

    assert_redirected_to edit_card_url(Card.order(:id).last)
  end

  test "편집 화면의 섹션과 미리보기 순서가 같다" do
    get edit_card_url(@card)

    assert_response :success
    ids = section_ids(@card).map(&:to_s)
    assert_equal ids, css_select("#block_forms > [data-block-id]").map { |item| item["data-block-id"] }
    assert_equal ids, css_select("#card_blocks > div").map { |item| item["id"].delete_prefix("preview_card_block_") }
  end

  test "편집 화면을 열어도 지운 요소가 되살아나지 않는다" do
    @card.card_blocks.reload.each { |block| block.blockable.destroy! }

    assert_no_difference("CardBlock.count") { get edit_card_url(@card) }
    assert_response :success
    assert_equal ["main"], section_ids(@card)
  end

  test "메인을 포함해 순서를 바꾼다" do
    ids = section_ids(@card)
    order = [ids[4], ids[1], "main", ids[3], ids[2]]

    patch sort_blocks_card_url(@card), params: { block_ids: order }

    assert_response :no_content
    assert_equal order, section_ids(@card)
  end

  test "메인 여백을 저장하면 실제 카드에 적용된다" do
    patch main_spacing_card_url(@card), params: { margin_top: 30, margin_right: 0, padding_left: 20 }

    assert_response :no_content
    assert_equal({ "margin_top" => 30, "padding_left" => 20 }, @card.reload.main_spacing)

    get card_url(@card, preview: 1)
    assert_select "#preview_card_block_main > .card-section[style=?]", "padding-top: 30px;"
    assert_select "#preview_card_block_main .card-section-box[style=?]", "padding-left: 20px;"
  end

  test "스타일 섹션은 맨 위에 고정이고 이동·숨기기·삭제가 없다" do
    get edit_card_url(@card)

    assert_select "#card_style_section + #block_forms"
    assert_select "#block_forms #card_style_section", 0
    assert_select "#card_style_section" do
      assert_select ".block-handle, .eye-switch, .block-delete", 0
    end
  end

  test "스타일을 저장하면 미리보기와 실제 카드에 적용되고 초기화하면 기본으로 돌아간다" do
    values = { background_color: "#112233", text_color: "#ffeedd", font_family: "myeongjo" }
    patch style_card_url(@card), params: { card: values }, as: :turbo_stream

    assert_turbo_stream action: "replace", target: "card_style"
    get card_url(@card, preview: 1)
    css = css_select("#card_style").text
    assert_includes css, "--card-background: #112233;"
    assert_includes css, "--card-text: #ffeedd;"
    assert_includes css, 'font-family: "Nanum Myeongjo", serif;'

    patch style_card_url(@card), params: { card: values, reset: 1 }, as: :turbo_stream
    assert_equal [nil, nil, nil], @card.reload.values_at(:background_color, :text_color, :font_family)
  end

  test "기본색인 글자는 카드 글자색을 따르고 직접 고른 색은 유지된다" do
    notice = block_of(@card, "Notice").blockable
    notice.update!(title_color: "#ff0000")
    @card.update!(title_color: "#212529")

    get card_url(@card, preview: 1)

    assert_select "#title_notice_#{notice.id} h1[style*=?]", "color: #ff0000;"
    assert_select "#content_notice_#{notice.id}[style*=?]", "color: var(--card-text, #333333);"
    assert_select "#preview_main_title h1[style*=?]", "color: var(--card-text, #212529);"
  end

  test "공통 여백은 모든 섹션에 적용되고 섹션에서 따로 정한 값이 우선한다" do
    notice = block_of(@card, "Notice")
    patch spacing_card_block_url(notice), params: { margin_top: 5 }
    patch style_card_url(@card), params: { card: { section_spacing: { margin_top: 20, padding_left: 999, padding_top: 0 } } }, as: :turbo_stream

    assert_turbo_stream action: "replace", target: "card_style"
    assert_equal({ "margin_top" => 20, "padding_left" => 60 }, @card.reload.section_spacing)

    get card_url(@card, preview: 1)
    assert_includes css_select("#card_style").text, "--section-margin-top: 20px;"
    assert_select "#preview_card_block_#{notice.id} > .card-section[style=?]", "padding-top: 5px;"
    assert_select "#preview_card_block_main > .card-section[style*=padding]", 0
  end

  test "모든 영역에 똑같이 적용하면 영역마다 정한 여백이 지워진다" do
    @card.update!(main_spacing: { "margin_top" => 5 })
    notice = block_of(@card, "Notice")
    notice.update!(spacing: { "padding_top" => 7 })
    other = create_card
    other.update!(main_spacing: { "margin_top" => 9 })
    values = { section_spacing: { margin_top: 20 } }

    patch style_card_url(@card), params: { card: values }, as: :turbo_stream
    assert_equal({ "padding_top" => 7 }, notice.reload.spacing)

    patch style_card_url(@card), params: { card: values, apply_all: 1 }, as: :turbo_stream
    assert_select "#card_style[data-spacing-cleared]"
    assert_equal [{}, {}, { "margin_top" => 20 }], [notice.reload.spacing, @card.reload.main_spacing, @card.section_spacing]
    assert_equal({ "margin_top" => 9 }, other.reload.main_spacing)
  end

  test "스타일을 초기화하면 공통 여백도 없어진다" do
    @card.update!(section_spacing: { "margin_top" => 20 })
    patch style_card_url(@card), params: { card: { font_family: "" }, reset: 1 }, as: :turbo_stream

    assert_equal({}, @card.reload.section_spacing)
  end

  test "목록에 없는 글꼴이나 색상 코드가 아닌 값은 저장하지 않는다" do
    [{ font_family: "x; }" }, { background_color: "red; }" }, { text_color: "#12" }].each do |values|
      patch style_card_url(@card), params: { card: values }, as: :turbo_stream

      assert_response :unprocessable_content
      assert_select "turbo-stream[target=card_style]", 0
    end
    assert_equal [nil, nil, nil], @card.reload.values_at(:background_color, :text_color, :font_family)
  end

  test "실제 카드에는 스크립트 없이 요소를 숨기는 AOS 스타일을 넣지 않는다" do
    get card_url(@card, preview: 1)

    assert_select "link[href*=aos]", 0
  end

  test "편집용 표시는 편집 화면에만 나온다" do
    get edit_card_url(@card)
    assert_select "#card_blocks .is-editable", section_ids(@card).size
    assert_select "#card_blocks .picture-empty", 1

    get card_url(@card, preview: 1)
    assert_response :success
    assert_select ".is-editable, .card-section-button, .picture-empty", 0
    assert_select ".card-credit a[href=?]", "https://www.jedaeroweb.co.kr"
  end

  test "만들 때 입력하지 않은 메인 항목은 숨김으로 시작하고 미리보기에 나오지 않는다" do
    post cards_url, params: { card: { title: "행사", event_time: "2027-02-01T12:00", place: "강당", zipcode: "", address: " ", address_detail: "" } }
    follow_redirect!

    { "title" => true, "event_time" => true, "place" => true, "address" => false }.each do |field, visible|
      assert_select "#card_main_#{field}_visible[checked]", visible ? 1 : 0
      assert_select "#preview_main_#{field} > *", visible ? 1 : 0
    end
  end

  test "숨겨진 빈 항목을 처음 입력하면 보이고, 입력된 항목을 직접 숨긴 것은 유지된다" do
    patch card_url(@card), params: { card: { place: "강당", address_detail: "2층" } }
    assert_equal [true, true], %w[place address].map { |field| @card.reload.main_field_visible?(field) }

    patch main_field_card_url(@card, "place"), params: { enabled: false }, as: :turbo_stream
    patch card_url(@card), params: { card: { place: "대강당" } }
    assert_not @card.reload.main_field_visible?("place")
  end

  test "글꼴을 종류별로 고를 수 있고 저장한 글꼴이 선택되어 있다" do
    @card.update!(font_family: "jua")
    get edit_card_url(@card)

    assert_select "#card_style_section select optgroup", 4
    assert_equal ["", *Card::FONTS.keys], css_select("#card_style_section select option").map { |option| option["value"] }
    assert_select "#card_style_section option[selected]", text: "배민 주아 (Jua)", count: 1
    assert_select "#card_style_section option[value=pen][data-url=?]", "https://fonts.googleapis.com/css2?family=Nanum+Pen+Script:wght@400&display=swap"
    assert_includes css_select("#card_style").text, '@import url("https://fonts.googleapis.com/css2?family=Jua:wght@400&display=swap");'
  end

  test "글자 크기를 바꾸면 따로 정한 크기에도 같은 비율이 적용되고 초기화하면 돌아온다" do
    notice = block_of(@card, "Notice").blockable
    patch style_card_url(@card), params: { card: { font_scale: 150 } }, as: :turbo_stream
    assert_turbo_stream action: "replace", target: "card_style"

    get card_url(@card, preview: 1)
    assert_includes css_select("#card_style").text, "--card-font-scale: 1.5;"
    assert_select "#content_notice_#{notice.id}[style*=?]", "font-size: calc(16px * var(--card-font-scale, 1));"

    patch style_card_url(@card), params: { card: { font_scale: 150 }, reset: 1 }, as: :turbo_stream
    assert_equal 100, @card.reload.font_scale
  end

  test "범위를 벗어난 글자 크기는 저장하지 않고 알려준다" do
    ["49", "201", "", "큰"].each do |value|
      patch style_card_url(@card), params: { card: { font_scale: value } }, as: :turbo_stream

      assert_response :unprocessable_content
      assert_select ".text-danger", text: /글자 크기/
    end
    assert_equal 100, @card.reload.font_scale
  end
end
