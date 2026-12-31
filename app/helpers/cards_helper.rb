module CardsHelper
  # 색상 입력칸은 비워 둘 수 없어, 고르지 않아도 저장되는 기본색
  DEFAULT_TEXT_COLORS = %w[#000000 #212529 #333333].freeze

  MAP_APP_URLS = {
    "kakao" => "https://map.kakao.com/",
    "naver" => "https://map.naver.com/",
    "google" => "https://www.google.com/maps",
    "apple" => "https://maps.apple.com/"
  }.freeze

  # 기본색 그대로인 글자는 스타일 섹션에서 정한 카드 글자색을 따른다
  def card_text_color(color)
    DEFAULT_TEXT_COLORS.include?(color.downcase) ? "var(--card-text, #{color})" : color
  end

  # 따로 정한 글자 크기에도 스타일 영역에서 정한 카드 전체 글자 크기(%)를 곱한다
  def card_font_size(size)
    "calc(#{size}px * var(--card-font-scale, 1))"
  end

  # {field}_color, _size, _align 값으로 style 속성을 만든다. 지정하지 않은 값은 넣지 않는다
  def text_style(record, field)
    color, size, align = %w[color size align].map { |name| record.public_send("#{field}_#{name}").presence }

    [
      ("color: #{card_text_color(color)};" if color),
      ("font-size: #{card_font_size(size)};" if size),
      ("text-align: #{align};" if align)
    ].compact.join(" ").presence
  end

  def event_time_style(card)
    card.event_time_style.presence || Card::EVENT_TIME_STYLES.first
  end

  # 화면 언어에 맞춘 날짜와 시각. part 는 cards.event_time.formats 의 이름
  def event_time_text(time, part)
    l(time, format: t("cards.event_time.formats.#{part}"))
  end

  # "오후 1시 5분"처럼 말하듯 쓴 시각. 정각이면 분을 쓰지 않는다
  def event_time_spoken_clock(time)
    event_time_text(time, time.min.zero? ? :spoken_hour : :spoken_time)
  end

  # 달력 모양에 쓰는 그 달의 주들. 다른 달의 날은 nil
  def event_time_weeks(time)
    first = time.to_date.beginning_of_month
    [*Array.new(first.wday), *(first..first.end_of_month)].in_groups_of(7)
  end

  def block_label(type)
    type == "CardPicture" ? CardPicture.model_name.human : t("blocks.#{type.underscore}")
  end

  # 영역에서 따로 정한 여백만 넣는다. 나머지는 .card-section 이 공통값(cards/_style)을 쓴다.
  # 바깥 여백도 padding 이다. margin 은 이웃한 요소의 여백과 겹쳐져 값을 바꿔도 그대로일 때가 있다
  def section_spacing_style(spacing, kind)
    SectionSpacing::SIDES.filter_map do |side|
      value = spacing["#{kind}_#{side}"]
      "padding-#{side}: #{value.to_i}px;" if value
    end.join(" ").presence
  end

  def font_url(font)
    "https://fonts.googleapis.com/css2?family=#{font[:name].tr(" ", "+")}:wght@#{font[:weights]}&display=swap"
  end

  # 글꼴 선택 목록: { 종류 => [[이름, 값, 예시에 쓸 정보], ...] }
  def font_options
    Card::FONTS.group_by { |_key, font| font[:group] }.to_h do |group, fonts|
      options = fonts.map do |key, font|
        name = I18n.locale == :ko ? "#{font[:label]} (#{font[:name]})" : font[:name]
        [name, key, { data: { url: font_url(font), family: "\"#{font[:name]}\", #{font[:fallback]}" } }]
      end
      [t("cards.style.font_groups.#{group}"), options]
    end
  end

  # 링크를 보냈을 때 나오는 설명과 사진. 카드에서 숨긴 내용은 넣지 않는다
  def card_share_description(card)
    return unless card.main_enabled?

    [
      ([event_time_text(card.event_time, :date), (event_time_spoken_clock(card.event_time) if card.event_time_clock?)].compact.join(" ") if card.main_field_visible?("event_time")),
      (card.place.presence if card.main_field_visible?("place"))
    ].compact.join(" · ").presence
  end

  # 보이기로 정한 지도 앱 버튼들: [[종류, 이름, 주소], ...]. 찍어 둔 위치, 카드 주소, 행사장명 순으로 찾아 열고,
  # 모두 비어 있으면 지도 첫 화면을 연다
  def map_links(map, card)
    apps = Map::LINK_APPS.select { |app| map.public_send("#{app}_link?") }
    return [] if apps.empty?

    if map.latitude.present? && map.longitude.present?
      point = "#{map.latitude},#{map.longitude}"
      name = ERB::Util.url_encode((map.title.presence || t("defaults.map_title")).tr(",", " "))
      paths = { "kakao" => "link/map/#{name},#{point}", "naver" => "p/search/#{point}",
                "google" => "/search/?api=1&query=#{point}", "apple" => "?ll=#{point}&q=#{name}" }
    elsif (query = card&.address.presence || card&.place.presence)
      query = ERB::Util.url_encode(query)
      paths = { "kakao" => "link/search/#{query}", "naver" => "p/search/#{query}",
                "google" => "/search/?api=1&query=#{query}", "apple" => "?q=#{query}" }
    end

    apps.map { |app| [app, t("maps.#{app}"), "#{MAP_APP_URLS[app]}#{paths&.fetch(app)}"] }
  end

  def map_app_logo(app)
    data = File.binread(Rails.root.join("app/assets/images/map_apps/#{app}.png"))
    "data:image/png;base64,#{Base64.strict_encode64(data)}"
  end

  def qr_png_data_uri(text)
    png = RQRCode::QRCode.new(text, level: :m).as_png(module_px_size: 12, border_modules: 4)
    "data:image/png;base64,#{Base64.strict_encode64(png.to_blob)}"
  end

  def card_share_picture(card)
    card.card_blocks.select(&:enabled?).each do |block|
      pictures = case block.blockable
                 when CardPicture then [block.blockable]
                 when Gallery then block.blockable.gallery_pictures
                 else []
                 end
      picture = pictures.find { |item| item.picture.present? }
      return picture.picture.url if picture
    end
    nil
  end
end
