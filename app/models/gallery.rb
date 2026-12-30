class Gallery < ApplicationRecord
  MAX_PICTURES = 9

  has_one :card_block, as: :blockable, dependent: :destroy

  has_many :gallery_pictures, -> { order(:position, :id) }, dependent: :destroy

  validates :title, presence: true, length: { maximum: 100 }

  validates :title_color,
            format: {
              with: /\A#(?:\h{3}|\h{6})\z/,
              message: :invalid_html_color
            },
            allow_blank: true

  validates :title_size,
            numericality: {
              only_integer: true,
              greater_than: 0,
              message: :must_be_positive
            },
            allow_blank: true

  validates :title_align,
            inclusion: { in: %w[left center right] },
            allow_blank: true

  # 지울 사진을 빼고 새 사진을 더했을 때 최대 장수를 넘는 수. 새 사진이 없으면 0
  def pictures_over_limit(files, remove_ids: [])
    added = Array.wrap(files).compact_blank.size
    return 0 if added.zero?

    [gallery_pictures.where.not(id: Array.wrap(remove_ids)).count + added - MAX_PICTURES, 0].max
  end

  # 이 갤러리의 사진만 설명을 바꾸거나 지운다
  def edit_pictures(alts: {}, remove_ids: [])
    transaction do
      gallery_pictures.where(id: remove_ids).destroy_all
      gallery_pictures.where(id: alts.keys).each { |picture| picture.update!(alt: alts[picture.id.to_s]) }
    end
  end

  # 올릴 수 있는 사진만 저장하고 order 대로 늘어놓은 뒤, 올리지 못한 이유를 돌려준다.
  # order 는 화면에 놓인 순서로, 이미 있는 사진은 번호, 새 사진은 "new"(files 순서대로)다
  def add_pictures(files, order: [])
    errors = []
    created = Array.wrap(files).compact_blank.map do |file|
      picture = gallery_pictures.build(picture: file)
      next picture if picture.save

      errors << "#{file.try(:original_filename)}: #{picture.errors.full_messages.to_sentence}"
      nil
    end

    # 저장하지 못한 사진이 목록에 남아 있으면 미리보기를 그릴 수 없다
    gallery_pictures.reset
    arrange_pictures(Array.wrap(order).map { |token| token == "new" ? created.shift&.id : token.to_i })
    errors
  end

  private

  # ids 에 없는 사진(다른 창에서 올린 사진 등)은 원래 순서대로 뒤에 둔다
  def arrange_pictures(ids)
    return if ids.empty?

    sorted = gallery_pictures.to_a.sort_by.with_index { |picture, index| [ids.index(picture.id) || ids.size, index] }
    transaction do
      sorted.each.with_index(1) { |picture, position| picture.update_columns(position: position) if picture.position != position }
    end
    gallery_pictures.reset
  end
end
