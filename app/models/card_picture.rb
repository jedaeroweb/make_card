class CardPicture < ApplicationRecord
  has_one :card_block, as: :blockable, dependent: :destroy

  mount_uploader :picture, CardPictureUploader

  # 편집 화면을 열면 빈 사진 블록부터 만들어지므로, 이미지는 사용자가 저장할 때 검사한다
  validates :alt, length: { maximum: 100 }
  validates :picture, presence: true, on: :update, unless: -> { remove_picture? || picture_upload_error? }

  private

  # 크기 초과 등으로 올리지 못했으면 그 이유만 알려 준다
  def picture_upload_error?
    picture_integrity_error || picture_processing_error
  end
end