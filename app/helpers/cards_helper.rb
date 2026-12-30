module CardsHelper
  # 색상 입력칸은 비워 둘 수 없어, 고르지 않아도 저장되는 기본색
  DEFAULT_TEXT_COLORS = %w[#000000 #212529 #333333].freeze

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
      (card.event_time.strftime("%Y-%m-%d %H:%M") if card.main_field_visible?("event_time")),
      (card.place.presence if card.main_field_visible?("place"))
    ].compact.join(" · ").presence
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
