class CardPicturesController < ApplicationController
  before_action :set_card
  before_action :set_card_picture

  def update
    if @card_picture.update(card_picture_params)
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to edit_card_path(@card), notice: t("flash.image_updated") }
      end
    else
      respond_to do |format|
        format.turbo_stream { render :update, status: :unprocessable_content }
        format.html { render "cards/edit", status: :unprocessable_content }
      end
    end
  end

  private

  def set_card
    @card = Card.find(params[:card_id])
  end

  def set_card_picture
    @card_picture = @card.card_pictures.find(params[:id])
  end

  def card_picture_params
    permitted = params.require(:card_picture).permit(:alt, :picture, :enable, :remove_picture)
    # 삭제로 표시했어도 새 이미지를 골랐으면 새 이미지로 바꾼다
    permitted[:picture].present? ? permitted.except(:remove_picture) : permitted
  end
end
