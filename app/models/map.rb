class Map < ApplicationRecord
  # 지도 아래에 버튼으로 보일 수 있는 지도 앱. 각각 {이름}_link 칸으로 켜고 끈다
  LINK_APPS = %w[kakao naver google apple].freeze

  has_one :card_block, as: :blockable, dependent: :destroy

  validates :latitude, numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 }, allow_nil: true
  validates :longitude, numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }, allow_nil: true
end
