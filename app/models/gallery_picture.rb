class GalleryPicture < ApplicationRecord
  belongs_to :gallery, counter_cache: true
  mount_uploader :picture, GalleryPictureUploader

  before_create { self.position = GalleryPicture.where(gallery_id: gallery_id).maximum(:position).to_i + 1 }

  # 크기 초과 등으로 올리지 못했으면 그 이유만 알려 준다
  validates :picture, presence: true, unless: -> { picture_integrity_error || picture_processing_error }
end
