class Card < ApplicationRecord
  # 메인에 나오는 항목과 기본 순서
  MAIN_FIELDS = %w[title event_time place address].freeze

  belongs_to :user, counter_cache: true, optional: true
  has_many :card_blocks, -> { order(:position) }, dependent: :destroy

  validates :title, presence: true, length: { maximum: 60 }
  validates :event_time, presence: true
  # 행사일이 지난 카드도 다른 항목은 고칠 수 있게, 일시를 바꿀 때만 검사한다
  validate :event_time_must_be_tomorrow_or_later, if: :will_save_change_to_event_time?

  validates :title_color, :event_time_color,
            format: { with: /\A#(?:\h{3}|\h{6})\z/, message: :invalid_html_color },
            allow_blank: true
  validates :title_size, :event_time_size,
            numericality: { only_integer: true, greater_than: 0, message: :must_be_positive },
            allow_blank: true
  validates :title_align, :event_time_align,
            inclusion: { in: %w[left center right] },
            allow_blank: true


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

  def full_address
    [zipcode, address, address_detail].compact_blank.join(" ")
  end

  private

  def event_time_must_be_tomorrow_or_later
    return if event_time.blank?

    if event_time < Time.zone.tomorrow.beginning_of_day
      errors.add(:event_time, :event_time_must_be_tomorrow_or_later)
    end
  end
end
