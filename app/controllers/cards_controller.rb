class CardsController < ApplicationController
  before_action :set_card, only: %i[show edit update destroy]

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
    @card_blocks = @card.card_blocks.includes(:blockable).order(:position)

    existing_types = @card_blocks.map(&:blockable_type)

    @new_card_picture = @card.card_pictures.build unless existing_types.include?("CardPicture")
    @new_notice       = create_notice_block_for(@card)      unless existing_types.include?("Notice")
    @new_gallery      = create_gallery_block_for(@card)  unless existing_types.include?("Gallery")
    @new_map          = @card.maps.build          unless existing_types.include?("Map")
  end

  def update
    if @card.update(card_params)
      redirect_to @card, notice: t("flash.card_updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @card.destroy
    redirect_to cards_path, notice: t("flash.card_deleted")
  end

  private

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

  def build_map_block_for(card)
    map = card.maps.build(
      title: t("defaults.map_title")
    )

    card.card_blocks.build(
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
    params.require(:card).permit(:title, :place, :zipcode, :address, :address_detail, :event_time)
  end
end