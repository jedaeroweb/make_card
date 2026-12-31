class CardsController < ApplicationController
  before_action :set_shared_card, only: %i[show download]
  before_action :set_card, only: %i[edit update destroy sort_blocks sort_main update_main update_main_field main_spacing style]

  def index
    @cards = Card.order(created_at: :desc)
  end

  # 받는 사람이 보는 화면이라 사이트 메뉴 없이 카드만 보여준다. preview=1 이면 만든 사람이 쓸 공유 도구를 아래에 붙인다
  def show
    render :show, layout: "card"
  end

  # 카드를 사진, 스타일, 글꼴까지 담은 ZIP 으로 내려받는다
  def download
    @card_file = true
    html = render_to_string(:download, layout: false, formats: [:html])

    response.headers["X-Robots-Tag"] = "noindex"
    send_data CardArchive.new(@card, html, site_url: root_url(locale: nil)).to_zip,
              filename: "#{ActiveStorage::Filename.new(@card.title).sanitized}.zip", type: "application/zip"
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

  def main_spacing
    @card.main_spacing = SectionSpacing.overrides(params.permit(*SectionSpacing::KEYS), @card.section_spacing)
    @card.save!(validate: false)

    head :no_content
  end

  # 카드 전체 스타일. "초기화"는 기본 모양으로 돌리고, "모든 영역에 똑같이 적용"은 영역마다 정한 여백을 지운다
  def style
    values = params.require(:card).permit(:background_color, :text_color, :font_family, :font_scale, section_spacing: SectionSpacing::KEYS)
    values[:section_spacing] = SectionSpacing.clean(values[:section_spacing]) if values.key?(:section_spacing)
    values = { background_color: nil, text_color: nil, font_family: nil, font_scale: 100, section_spacing: {} } if params[:reset]
    @spacing_cleared = params[:apply_all].present?
    values[:main_spacing] = {} if @spacing_cleared
    saved = Card.transaction do
      @card.update(values) && (@spacing_cleared ? @card.card_blocks.each { |block| block.update!(spacing: {}) } : true)
    end

    respond_to do |format|
      format.turbo_stream { render :style, status: saved ? :ok : :unprocessable_content }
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
    @card.card_blocks.reset
    ActiveRecord::Associations::Preloader.new(records: @card.card_blocks.to_a, associations: :blockable).call

    # 저장하지 못한 값(빈 일시 등)이 아니라 저장되어 있는 카드를 미리보기에 보여준다
    @preview_card = @card.errors.any? ? Card.find(@card.id) : @card
  end

  # 예전에 보낸 숫자 주소는 난수 주소로 옮긴다
  def set_shared_card
    @card = Card.find_shared(params[:id])
    redirect_to({ id: @card.token, preview: params[:preview].presence }) if params[:id] != @card.token
  end

  def set_card
    @card = Card.find(params[:id])
  end

  def card_params
    params.require(:card).permit(:title, :place, :zipcode, :address, :address_detail, :event_time,
                                 :title_size, :title_color, :title_align,
                                 :event_time_size, :event_time_color, :event_time_align,
                                 :event_time_style, :event_time_clock)
  end
end