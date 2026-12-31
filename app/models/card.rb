class Card < ApplicationRecord
  # 메인에 나오는 항목과 기본 순서
  MAIN_FIELDS = %w[title event_time place address].freeze

  # 카드 전체에 쓸 수 있는 한글 글꼴. 모두 무료(SIL Open Font License)이고 Google Fonts 에서 불러온다.
  # name 은 Google Fonts 이름, label 은 한국어 화면에 보여줄 이름
  FONTS = {
    "gothic" => { group: :gothic, name: "Noto Sans KR", label: "본고딕", weights: "400;700", fallback: "sans-serif" },
    "nanum_gothic" => { group: :gothic, name: "Nanum Gothic", label: "나눔고딕", weights: "400;700", fallback: "sans-serif" },
    "gowun_dodum" => { group: :gothic, name: "Gowun Dodum", label: "고운돋움", weights: "400", fallback: "sans-serif" },
    "plex" => { group: :gothic, name: "IBM Plex Sans KR", label: "IBM 플렉스 산스", weights: "400;700", fallback: "sans-serif" },
    "sunflower" => { group: :gothic, name: "Sunflower", label: "해바라기", weights: "500;700", fallback: "sans-serif" },
    "myeongjo" => { group: :serif, name: "Nanum Myeongjo", label: "나눔명조", weights: "400;700", fallback: "serif" },
    "noto_serif" => { group: :serif, name: "Noto Serif KR", label: "본명조", weights: "400;700", fallback: "serif" },
    "gowun_batang" => { group: :serif, name: "Gowun Batang", label: "고운바탕", weights: "400;700", fallback: "serif" },
    "hahmlet" => { group: :serif, name: "Hahmlet", label: "함렛", weights: "400;700", fallback: "serif" },
    "song_myung" => { group: :serif, name: "Song Myung", label: "송명", weights: "400", fallback: "serif" },
    "pen" => { group: :handwriting, name: "Nanum Pen Script", label: "나눔손글씨 펜", weights: "400", fallback: "cursive" },
    "nanum_brush" => { group: :handwriting, name: "Nanum Brush Script", label: "나눔손글씨 붓", weights: "400", fallback: "cursive" },
    "gaegu" => { group: :handwriting, name: "Gaegu", label: "개구", weights: "400;700", fallback: "cursive" },
    "hi_melody" => { group: :handwriting, name: "Hi Melody", label: "하이멜로디", weights: "400", fallback: "cursive" },
    "gamja_flower" => { group: :handwriting, name: "Gamja Flower", label: "감자꽃", weights: "400", fallback: "cursive" },
    "poor_story" => { group: :handwriting, name: "Poor Story", label: "서툰이야기", weights: "400", fallback: "cursive" },
    "single_day" => { group: :handwriting, name: "Single Day", label: "싱글데이", weights: "400", fallback: "cursive" },
    "dokdo" => { group: :handwriting, name: "East Sea Dokdo", label: "동해독도", weights: "400", fallback: "cursive" },
    "jua" => { group: :display, name: "Jua", label: "배민 주아", weights: "400", fallback: "sans-serif" },
    "do_hyeon" => { group: :display, name: "Do Hyeon", label: "배민 도현", weights: "400", fallback: "sans-serif" },
    "yeon_sung" => { group: :display, name: "Yeon Sung", label: "배민 연성", weights: "400", fallback: "sans-serif" },
    "black_han_sans" => { group: :display, name: "Black Han Sans", label: "검은고딕", weights: "400", fallback: "sans-serif" },
    "dongle" => { group: :display, name: "Dongle", label: "동글", weights: "400;700", fallback: "sans-serif" },
    "cute_font" => { group: :display, name: "Cute Font", label: "귀여운 폰트", weights: "400", fallback: "sans-serif" },
    "stylish" => { group: :display, name: "Stylish", label: "스타일리시", weights: "400", fallback: "sans-serif" },
    "gugi" => { group: :display, name: "Gugi", label: "구기", weights: "400", fallback: "sans-serif" },
    "bagel_fat" => { group: :display, name: "Bagel Fat One", label: "베이글팻", weights: "400", fallback: "sans-serif" }
  }.freeze

  belongs_to :user, counter_cache: true, optional: true
  has_many :card_blocks, -> { order(:position) }, dependent: :destroy, inverse_of: :card

  validates :title, presence: true, length: { maximum: 60 }
  validates :event_time, presence: true

  validates :title_color, :event_time_color, :background_color, :text_color,
            format: { with: /\A#(?:\h{3}|\h{6})\z/, message: :invalid_html_color },
            allow_blank: true
  validates :title_size, :event_time_size,
            numericality: { only_integer: true, greater_than: 0, message: :must_be_positive },
            allow_blank: true
  validates :title_align, :event_time_align,
            inclusion: { in: %w[left center right] },
            allow_blank: true


  # 행사 일시를 보여 주는 모양. 모양마다 cards/_event_time 에 그리는 법이 있고, 고르지 않았으면 맨 앞의 것이다
  EVENT_TIME_STYLES = %w[two_lines basic text dots columns calendar dday countdown].freeze
  validates :event_time_style, inclusion: { in: EVENT_TIME_STYLES }, allow_blank: true

  # 카드 전체 글자 크기(%)
  FONT_SCALE = (50..200)
  validates :font_scale, numericality: { only_integer: true, in: FONT_SCALE }

  validates :font_family, inclusion: { in: FONTS.keys }, allow_blank: true

  has_many :card_pictures,
           through: :card_blocks,
           source: :blockable,
           source_type: "CardPicture"

  has_many :galleries,
           through: :card_blocks,
           source: :blockable,
           source_type: "Gallery"

  has_many :notices,
           through: :card_blocks,
           source: :blockable,
           source_type: "Notice"

  has_many :maps,
           through: :card_blocks,
           source: :blockable,
           source_type: "Map"

  # 비워 둘 수 있는 메인 항목과 그 값이 들어가는 칸
  OPTIONAL_MAIN_FIELDS = { "place" => %w[place], "address" => %w[zipcode address address_detail] }.freeze

  # 만들 때 입력하지 않은 항목은 숨겨 두고, 나중에 처음 입력하면 다시 보여준다
  before_create { OPTIONAL_MAIN_FIELDS.each { |field, columns| set_main_field_visible(field, false) if columns.all? { |column| self[column].blank? } } }
  before_update :show_filled_main_fields

  # 지운 요소가 되살아나지 않게, 기본 요소는 카드를 만들 때 한 번만 넣는다
  after_create { CardBlock::TYPES.each { |type| add_block!(type) } }

  # 받는 사람에게 보내는 주소에 쓴다. 편집 주소의 숫자 id 로 잘못 읽히지 않게 글자로 시작한다
  before_create { self.token ||= self.class.generate_token }

  def self.generate_token
    ("a".."z").to_a.sample(random: SecureRandom) + SecureRandom.base36(15)
  end

  # 보낸 주소의 토큰으로 찾는다. 예전에 보낸 숫자 주소도 찾는다
  def self.find_shared(key)
    key.to_s.match?(/\A\d+\z/) ? find(key) : find_by!(token: key.to_s)
  end

  # 관리자 화면의 검색. 제목, 장소, 주소의 일부나 보낸 주소의 토큰으로 찾는다
  def self.search(word)
    word = word.to_s.strip
    return all if word.empty?

    where("title LIKE :pattern ESCAPE '!' OR place LIKE :pattern ESCAPE '!' OR address LIKE :pattern ESCAPE '!' OR token = :word",
          pattern: "%#{sanitize_sql_like(word, '!')}%", word: word)
  end

  # 카드에 넣은 글, 사진, 지도까지 함께 지운다. 그냥 destroy 하면 올린 사진이 남는다
  def destroy_with_contents
    transaction do
      card_blocks.map(&:blockable).compact.each(&:destroy!)
      card_blocks.reset
      destroy!
    end
  end

  def main_fields
    (main_order.to_s.split(",") & MAIN_FIELDS) | MAIN_FIELDS
  end

  def main_fields=(fields)
    self.main_order = ((Array(fields) & MAIN_FIELDS) | MAIN_FIELDS).join(",")
  end

  def main_field_visible?(field)
    main_hidden.to_s.split(",").exclude?(field)
  end

  def set_main_field_visible(field, visible)
    hidden = main_hidden.to_s.split(",") & MAIN_FIELDS
    self.main_hidden = (visible ? hidden - [field] : hidden | [field]).join(",")
  end

  # 화면에 나오는 순서대로 블록들과 메인(:main)
  def sections
    before, after = card_blocks.partition { |block| block.position <= main_position }
    [*before, :main, *after]
  end

  # 기본값이 채워진 요소를 만들어 맨 아래에 붙인다. type 은 CardBlock::TYPES 중 하나
  def add_block!(type)
    transaction do
      # 뒤쪽 블록을 지웠으면 메인이 마지막일 수 있으므로 메인보다도 뒤에 둔다
      last_position = [card_blocks.maximum(:position) || 0, main_position].max
      card_blocks.create!(blockable: build_blockable(type), position: last_position + 1)
    end
  end

  def full_address
    [zipcode, address, address_detail].compact_blank.join(" ")
  end

  private

  def show_filled_main_fields
    OPTIONAL_MAIN_FIELDS.each do |field, columns|
      was_blank = columns.all? { |column| attribute_in_database(column).blank? }
      set_main_field_visible(field, true) if was_blank && columns.any? { |column| self[column].present? }
    end
  end

  def build_blockable(type)
    case type
    when "Notice"
      Notice.create!(
        title: I18n.t("defaults.notice_title"),
        content: ApplicationController.helpers.simple_format(I18n.t("defaults.notice_body")),
        title_color: "#333333",
        content_color: "#333333"
      )
    when "Gallery" then Gallery.create!(title: I18n.t("defaults.gallery_title"))
    when "Map" then Map.create!(title: I18n.t("defaults.map_title"))
    when "CardPicture" then CardPicture.create! # 비어 있는 채로 만들고, 업로드하면 채워진다
    else raise ArgumentError, "unknown block type: #{type}"
    end
  end
end
