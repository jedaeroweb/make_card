class GalleriesController < ApplicationController
  before_action :set_gallery, only: %i[show edit update destroy]

  def index
    @galleries = Gallery.order(created_at: :desc)
  end

  def show
  end

  def new
    @gallery = Gallery.new
  end

  def create
    @gallery = Gallery.new(gallery_params)

    if @notice.save
      respond_to do |format|
        format.html { redirect_to notices_path, notice: t("flash.gallery_created") }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.turbo_stream { render :create, status: :unprocessable_entity }
      end
    end
  end

  def edit
  end

  def update
    over = @gallery.pictures_over_limit(params[:gallery_pictures], remove_ids: params[:remove_picture_ids])
    @gallery.assign_attributes(gallery_params)

    if over.zero? && @gallery.save
      @gallery.edit_pictures(alts: picture_alts, remove_ids: params[:remove_picture_ids])
      @upload_errors = @gallery.add_pictures(params[:gallery_pictures], order: params[:picture_order])

      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to @gallery, notice: t("flash.saved") }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.update(
            helpers.dom_id(@gallery, :form_errors),
            partial: "gallery_pictures/errors",
            locals: { messages: over.zero? ? @gallery.errors.full_messages : [helpers.gallery_over_limit_text(over)] }
          ), status: :unprocessable_content
        end
        format.html { render :edit }
      end
    end
  end

  def destroy
    @gallery.destroy

    respond_to do |format|
      format.html { redirect_to galleries_path, notice: t("flash.deleted") }
      format.turbo_stream
    end
  end

  private

  def set_gallery
    @gallery = Gallery.find(params[:id])
  end

  # 사진 번호 => 설명
  def picture_alts
    params.fetch(:picture_alts, {}).permit!.to_h
  end

  def gallery_params
    params.require(:gallery).permit(:title, :title_size, :title_color, :title_align)
  end
end