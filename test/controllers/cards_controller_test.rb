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

    get card_url(@card.token)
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
    get card_url(@card.token)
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

    get card_url(@card.token)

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

    get card_url(@card.token)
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
    get card_url(@card.token)

    assert_select "link[href*=aos]", 0
  end

  test "편집용 표시는 편집 화면에만 나온다" do
    get edit_card_url(@card)
    assert_select "#card_blocks .is-editable", section_ids(@card).size
    assert_select "#card_blocks .picture-empty", 1

    get card_url(@card.token)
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

    get card_url(@card.token)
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

  test "실제 화면 보기에서만 주소 복사와 QR 코드가 나오고 보내는 주소에는 preview 가 없다" do
    get edit_card_url(@card)
    assert_select "a[data-controller=preview][href=?]", card_path(@card.token, preview: 1)

    get card_url(@card.token, preview: 1)
    assert_select ".card-frame + .card-share" do
      assert_select "input[readonly][value=?]", card_url(@card.token)
      assert_select "details a[download$='.png'][href^='data:image/png;base64,']", 1
    end

    get card_url(@card.token)
    assert_select ".card-frame", 1
    assert_select ".card-share", 0
  end

  test "행사 일시를 고른 모양으로 보여주고 시각은 숨길 수 있다" do
    @card.update!(event_time: Time.zone.local(2027, 5, 1, 13, 5))
    texts = {
      nil => "2027년 5월 1일 토요일 오후 1:05", "basic" => "2027년 5월 1일 오후 1시 5분",
      "text" => "2027년 5월 1일 토요일 오후 1:05", "two_lines" => "2027년 5월 1일 토요일 오후 1:05",
      "dots" => "2027. 05. 01 SAT · PM 1:05", "columns" => "5월 1 토요일 오후 1:05"
    }
    texts.each do |style, text|
      @card.update!(event_time_style: style)
      { true => text, false => text.sub(/( ·)? (오후|PM) .*\z/, "") }.each do |clock, expected|
        @card.update!(event_time_clock: clock)
        get card_url(@card.token)
        assert_equal expected, css_select("#preview_main_event_time .event-time").text.squish
      end
    end

    @card.update!(event_time_style: "calendar", event_time_clock: true)
    get card_url(@card.token)
    assert_select ".event-time-calendar caption", "2027년 5월"
    assert_equal "1", css_select(".event-time-day").text
    assert_equal (1..31).to_a, css_select(".event-time-calendar td").map { |cell| cell.text.to_i }.reject(&:zero?)

    # 시각을 숨기면 카운트다운과 링크 설명에도 시각이 드러나지 않는다
    @card.update!(event_time_style: "countdown")
    get card_url(@card.token)
    assert_select "[data-controller=countdown][data-at='2027-05-01T13:05:00+09:00'] [data-unit]", 4
    @card.update!(event_time_clock: false)
    get card_url(@card.token)
    assert_select "[data-unit]", 1
    assert_not response.body.match?(/13:05|1:05|1시/), "숨긴 시각이 HTML 에 남아 있다"
  end

  test "간단한 일시 모양은 언어마다 자연스럽게 쓰고 정각이면 분을 뺀다" do
    @card.update!(event_time_style: "basic")
    { "ko" => ["2027년 5월 1일 오후 1시 5분", "2027년 5월 1일 오후 1시"], "en" => ["May 1, 2027 at 1:05 PM", "May 1, 2027 at 1:00 PM"],
      "ja" => ["2027年5月1日 13時5分", "2027年5月1日 13時"], "zh-CN" => ["2027年5月1日 下午1点5分", "2027年5月1日 下午1点"],
      "de" => ["1. Mai 2027 um 13:05 Uhr", "1. Mai 2027 um 13 Uhr"], "es" => ["1 de mayo de 2027 · 13:05 h", "1 de mayo de 2027 · 13:00 h"],
      "fr" => ["1 mai 2027 à 13 h 05", "1 mai 2027 à 13 h"] }.each do |locale, texts|
      [5, 0].zip(texts) do |minute, text|
        @card.update!(event_time: Time.zone.local(2027, 5, 1, 13, minute))
        get card_url(@card.token, locale: locale)
        assert_equal text, css_select("#preview_main_event_time .event-time").text.squish
        assert_select "meta[property='og:description'][content=?]", text
      end
    end
  end

  test "일시 모양을 편집 화면에서 골라 저장하고 목록에 없는 값은 막는다" do
    get edit_card_url(@card)
    assert_select "select[name='card[event_time_style]'] option", Card::EVENT_TIME_STYLES.size
    assert_select "select[name='card[event_time_style]'] option:first-child[selected][value=two_lines]"
    %w[title event_time].each { |field| assert_select "select[name='card[#{field}_align]'] option[selected][value=center]" }
    assert_equal Card::EVENT_TIME_STYLES, css_select(".event-time-sample").map { |sample| sample["data-style"] }

    patch card_url(@card), params: { card: { event_time_style: "calendar", event_time_clock: "0" } }
    assert_equal ["calendar", false], @card.reload.values_at(:event_time_style, :event_time_clock)
    patch card_url(@card), params: { card: { event_time_style: "<b>", event_time: "" } }
    assert_response :unprocessable_content
    assert_equal "calendar", @card.reload.event_time_style
  end

  test "모든 언어에 일시 모양 이름과 날짜 이름이 있다" do
    I18n.available_locales.each do |locale|
      names = Card::EVENT_TIME_STYLES.map { |style| I18n.t!("cards.event_time.styles.#{style}", locale: locale, fallback: false) }
      assert_equal names.uniq, names
      assert_equal [7, 7, 13], %w[day_names abbr_day_names month_names].map { |key| I18n.t!("date.#{key}", locale: locale, fallback: false).size }
    end
  end

  test "카운트다운을 고른 카드의 ZIP 에만 스크립트가 들어간다" do
    offline = ->(_url) { raise "offline" }
    assert_empty with_http_response(offline) { download_files }.keys.grep(/js/)

    @card.update!(event_time_style: "dday")
    files = with_http_response(offline) { download_files }
    assert_no_match(/^(import|export)/, files["js/countdown.js"])
    assert_equal ["js/countdown.js"], Nokogiri::HTML5(files["index.html"]).css("script").map { |script| script["src"] }
  end

  test "보내는 주소에는 난수 문자열이 들어가고 숫자 id 는 보이지 않는다" do
    assert_match(/\A[a-z][a-z0-9]{15}\z/, @card.token)
    assert_not_equal @card.token, create_card.token
    @card.update!(address: "서울 중구")

    get card_url(@card.token, preview: 1)
    assert_response :success
    assert_select ".card-share-url[value=?]", "http://www.example.com/cards/#{@card.token}"
    assert_no_match(%r{cards/#{@card.id}\b|card_id=#{@card.id}\b|card-#{@card.id}\b}, response.body)

    # 예전에 보낸 숫자 주소는 옮겨 준다
    get "/cards/#{@card.id}"
    assert_redirected_to card_url(@card.token)
    get "/cards/#{@card.id}/download"
    assert_redirected_to download_card_url(@card.token)

    # 받은 주소에 edit 를 붙여도 편집할 수 없다
    ["/cards/#{@card.token}/edit", "/cards/#{@card.token.next}"].each do |path|
      get path
      assert_response :not_found
    end
  end

  test "카드를 상대 경로만 쓰는 ZIP 으로 내려받는다" do
    @card.update!(title: "우리/결혼", address: "서울 중구 세종대로 110")
    sample = file_fixture("sample.png")
    photo = block_of(@card, "CardPicture").blockable.tap { |picture| picture.update!(picture: sample.open) }
    picture = block_of(@card, "Gallery").blockable.gallery_pictures.create!(picture: sample.open)

    get card_url(@card.token, preview: 1)
    assert_select ".card-share a[download][href=?]", download_card_path(@card.token)

    files = with_http_response(->(_url) { raise "offline" }) { download_files }
    assert_match(/\Aattachment; .*\.zip/, response.headers["Content-Disposition"])
    images = ["images/photo/#{photo.id}_large.webp", "images/gallery/#{picture.id}_thumb.webp", "images/gallery/#{picture.id}.webp"]
    assert_equal ["index.html", "css/card.css", *images].sort, files.keys.sort
    assert_equal File.binread(picture.picture.path), files[images.last]

    page = Nokogiri::HTML5(files["index.html"].force_encoding("UTF-8"))
    assert_equal images.first(2), page.css("img").map { |image| image["src"] }
    assert_equal images.last, page.at_css(".gallery-section a")["href"]
    assert_empty page.css("script, base, [data-controller]")
    assert_equal ["css/card.css"], page.css("link").map { |link| link["href"] }
    assert_no_match(%r{example\.com|(?:src|href)="/}, page.to_html)
    assert_nil page.at_css("[data-map-image]"), "지도를 만들지 못하면 자리를 뺀다"
  end

  test "내려받는 ZIP 에 고른 글꼴을 담고 받지 못하면 인터넷에서 불러온다" do
    @card.update!(font_family: "pen")
    css = "@font-face { src: url(https://fonts.gstatic.com/l/font?kit=1) format('woff2'); }"

    files = with_http_response(->(url) { url.include?("gstatic") ? "FONT" : css }) { download_files }
    assert_equal "@font-face { src: url(../fonts/pen-1.woff2) format('woff2'); }", files["css/fonts.css"]
    assert_equal "FONT", files["fonts/pen-1.woff2"]
    assert_no_match(/googleapis/, files["index.html"])

    files = with_http_response(->(_url) { raise "offline" }) { download_files }
    assert_match(/\A@import url\("https:\/\/fonts\.googleapis\.com/, files["css/fonts.css"])
    assert_empty files.keys.grep(/\Afonts/)
  end

  test "내려받는 ZIP 에는 지도가 이미지로 들어간다" do
    map = block_of(@card, "Map").blockable
    map.update!(latitude: 37.5665, longitude: 126.9780)
    tile = Vips::Image.black(256, 256, bands: 3).pngsave_buffer
    urls = []

    files = with_http_response(->(url) { urls << url; tile }) { download_files }

    image = Vips::Image.new_from_buffer(files["images/map/#{map.id}.webp"], "")
    assert_equal [420, 280], [image.width, image.height]
    # 서울시청이 들어 있는 조각
    assert_includes urls, "https://tile.openstreetmap.org/16/55883/25378.png"
    page = Nokogiri::HTML5(files["index.html"].force_encoding("UTF-8"))
    assert_equal "images/map/#{map.id}.webp", page.at_css(".map-section img")["src"]
    assert_match(/OpenStreetMap/, page.at_css(".map-section small").text)
    assert_empty page.css(".map-link"), "보이기로 하지 않으면 버튼이 없다"
  end

  test "좌표가 없으면 카드 주소로 찾은 위치를 지도 이미지로 만든다" do
    @card.update!(address: "서울 중구 세종대로 110")
    original = KakaoAddressService.method(:search)
    KakaoAddressService.define_singleton_method(:search) { |_query| { "documents" => [{ "x" => "126.9780", "y" => "37.5665" }] } }
    tile = Vips::Image.black(256, 256, bands: 3).pngsave_buffer
    urls = []

    files = with_http_response(->(url) { urls << url; tile }) { download_files }

    assert_equal 1, files.keys.grep(%r{\Aimages/map/}).size
    assert_includes urls, "https://tile.openstreetmap.org/16/55883/25378.png"
  ensure
    KakaoAddressService.define_singleton_method(:search, original)
  end

  test "위치도 주소도 없으면 미리보기, 카드, ZIP 에 핀 없는 기본 지도가 나온다" do
    map = block_of(@card, "Map").blockable
    [edit_card_url(@card), card_url(@card.token)].each do |url|
      get url
      assert_select "#map_#{map.id} [data-controller=map-view]", 1
      assert_select "#map_#{map.id} [data-map-view-latitude-value], #map_#{map.id} [data-map-view-search-url-value]", 0
    end

    urls = []
    tile = Vips::Image.black(256, 256, bands: 3).pngsave_buffer
    files = with_http_response(->(url) { urls << url; tile }) { download_files }
    assert files.key?("images/map/#{map.id}.webp")
    assert urls.all? { |url| url.start_with?("https://tile.openstreetmap.org/16/") }
    page = Nokogiri::HTML5(files["index.html"].force_encoding("UTF-8"))
    assert page.at_css(".map-section img")
    assert_nil page.at_css("[data-map-pin]")
  end

  test "지도 앱 버튼은 보이기로 한 것만 미리보기, 카드, ZIP 에 똑같이 나온다" do
    map = block_of(@card, "Map").blockable
    title = "%EC%98%A4%EC%8B%9C%EB%8A%94%20%EA%B8%B8"
    point = { "kakao" => "https://map.kakao.com/link/map/#{title},37.5665,126.978", "naver" => "https://map.naver.com/p/search/37.5665,126.978",
              "google" => "https://www.google.com/maps/search/?api=1&query=37.5665,126.978", "apple" => "https://maps.apple.com/?ll=37.5665,126.978&q=#{title}" }
    hrefs = -> { css_select(".map-link").map { |link| link["href"] } }

    get edit_card_url(@card)
    assert_select "form[action=?] input[type=checkbox][role=switch]:not([checked])", map_path(map), 4

    [[], *point.keys.map { |app| [app] }, point.keys].each do |apps|
      switches = point.keys.to_h { |app| ["#{app}_link", apps.include?(app) ? "1" : "0"] }
      patch map_url(map), params: { map: { latitude: 37.5665, longitude: 126.978, **switches } }, as: :turbo_stream
      assert_equal point.values_at(*apps), hrefs.call

      get card_url(@card.token)
      assert_equal point.values_at(*apps), hrefs.call

      page = Nokogiri::HTML5(with_http_response(->(_url) { raise "offline" }) { download_files }["index.html"].force_encoding("UTF-8"))
      assert_equal point.values_at(*apps), page.css(".map-link").map { |link| link["href"] }
    end

    map.reload.update!(latitude: nil, longitude: nil)
    # 위치도 주소도 없어도 미리보기와 카드에 똑같이 나온다
    [edit_card_url(@card), card_url(@card.token)].each do |url|
      get url
      assert_equal %w[https://map.kakao.com/ https://map.naver.com/ https://www.google.com/maps https://maps.apple.com/], hrefs.call
    end

    @card.update!(address: "서울 중구")
    get card_url(@card.token)
    query = "%EC%84%9C%EC%9A%B8%20%EC%A4%91%EA%B5%AC"
    assert_equal ["https://map.kakao.com/link/search/#{query}", "https://map.naver.com/p/search/#{query}",
                  "https://www.google.com/maps/search/?api=1&query=#{query}", "https://maps.apple.com/?q=#{query}"], hrefs.call
  end

  private

  def download_files
    get download_card_url(@card.token)
    assert_response :success
    Zip::File.open_buffer(StringIO.new(response.body)) { |zip| return zip.to_h { |entry| [entry.name, entry.get_input_stream.read] } }
  end

  def with_http_response(response)
    original = CardArchive.method(:http_get)
    CardArchive.define_singleton_method(:http_get) { |url, **| response.call(url) }
    yield
  ensure
    CardArchive.define_singleton_method(:http_get, original)
  end
end
