class CardsController < ApplicationController
  before_action :set_card, only: %i[show edit update destroy sort_blocks sort_main update_main update_main_field]

  def index
    @cards = Card.order(created_at: :desc)
  end

  def show
    render :show, layout: "card" if params[:preview].present?
  end

  def new
    @card = Card.new
  end

  def create
    @card = Card.new(card_params)

    if @card.save
      redirect_to edit_card_path(@card), notice: t("flash.card_created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    prepare_edit
  end

  def update
    if @card.update(card_params)
      redirect_to edit_card_path(@card), notice: t("flash.card_updated")
    else
      prepare_edit
      render :edit, status: :unprocessable_entity
    end
  end

  # block_ids 에는 블록 id 와 메인을 뜻하는 "main" 이 순서대로 들어 있다
  def sort_blocks
    blocks = @card.card_blocks.index_by { |block| block.id.to_s }
    ids = Array(params[:block_ids]).map(&:to_s)
    main_position = (ids.take_while { |id| id != "main" } & blocks.keys).size if ids.include?("main")

    Card.transaction do
      # 목록에 없는 블록(그 사이 추가된 사진 등)은 뒤에 둔다
      ((ids & blocks.keys) | blocks.keys).each.with_index(1) { |id, position| blocks[id].update!(position: position) }

      if main_position
        @card.main_position = main_position
        @card.save!(validate: false)
      end
    end

    head :no_content
  end

  def sort_main
    @card.main_fields = params[:fields]
    @card.save!(validate: false)

    head :no_content
  end

  def update_main
    @card.main_enabled = ActiveModel::Type::Boolean.new.cast(params[:enabled])
    @card.save!(validate: false)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(@card) }
    end
  end

  def update_main_field
    @field = params[:field]
    # 여러 항목을 연달아 바꿔도 서로 덮어쓰지 않게 잠근다
    @card.with_lock do
      @card.set_main_field_visible(@field, ActiveModel::Type::Boolean.new.cast(params[:enabled]))
      @card.save!(validate: false)
    end

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(@card) }
    end
  end

  def destroy
    @card.destroy
    redirect_to cards_path, notice: t("flash.card_deleted")
  end

  private

  # 편집 화면에 필요한 값. 저장에 실패해 다시 그릴 때도 쓴다
  def prepare_edit
    existing_types = @card.card_blocks.pluck(:blockable_type)

    @new_card_picture = CardPicture.new unless existing_types.include?("CardPicture")
    create_notice_block_for(@card)  unless existing_types.include?("Notice")
    create_gallery_block_for(@card) unless existing_types.include?("Gallery")
    create_map_block_for(@card)     unless existing_types.include?("Map")

    @card.card_blocks.reset
    ActiveRecord::Associations::Preloader.new(records: @card.card_blocks.to_a, associations: :blockable).call

    # 저장하지 못한 값(빈 일시 등)이 아니라 저장되어 있는 카드를 미리보기에 보여준다
    @preview_card = @card.errors.any? ? Card.find(@card.id) : @card
  end

  def create_gallery_block_for(card)
    gallery = Gallery.create!(title: t("defaults.gallery_title"))
    card.card_blocks.create!(
      blockable: gallery,
      position: next_position(card)
    )
    gallery
  end

  def create_notice_block_for(card)
    content_html = ApplicationController.helpers.simple_format(t("defaults.notice_body"))

    notice = Notice.create!(
      title: t("defaults.notice_title"),
      content: content_html,
      title_color: "#333333",
      content_color: "#333333"
    )

    card.card_blocks.create!(
      blockable: notice,
      position: next_position(card)
    )
    notice
  end

  def create_map_block_for(card)
    map = Map.create!(title: t("defaults.map_title"))
    card.card_blocks.create!(
      blockable: map,
      position: next_position(card)
    )
    map
  end

  def build_card_picture_block_for(card)
    card_picture = card.card_pictures.build

    card.card_blocks.build(
      blockable: card_picture,
      position: next_position(card)
    )

    card_picture
  end

  def next_position(card)
    (card.card_blocks.maximum(:position) || 0) + 1
  end

  def set_card
    @card = Card.find(params[:id])
  end

  def card_params
    params.require(:card).permit(:title, :place, :zipcode, :address, :address_detail, :event_time,
                                 :title_size, :title_color, :title_align,
                                 :event_time_size, :event_time_color, :event_time_align)
  end
end