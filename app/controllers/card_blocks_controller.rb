class CardBlocksController < ApplicationController
  def create
    @card = Card.find(params[:card_id])
    return head :unprocessable_content unless CardBlock::TYPES.include?(params[:blockable_type])

    @card_block = @card.add_block!(params[:blockable_type])

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(@card) }
    end
  end

  def update
    @card_block = CardBlock.find(params[:id])
    @card_block.update!(enabled: ActiveModel::Type::Boolean.new.cast(params[:enabled]))

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(@card_block.card) }
    end
  end

  def spacing
    block = CardBlock.find(params[:id])
    block.update!(spacing: SectionSpacing.overrides(params.permit(*SectionSpacing::KEYS), block.card.section_spacing))

    head :no_content
  end

  # 블록과 그 내용(올린 이미지 포함)을 함께 지운다
  def destroy
    @card_block = CardBlock.find(params[:id])
    card = @card_block.card
    @card_block.blockable.destroy!

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(card) }
    end
  end
end
