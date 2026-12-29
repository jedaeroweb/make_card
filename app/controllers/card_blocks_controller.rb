class CardBlocksController < ApplicationController
  def update
    @card_block = CardBlock.find(params[:id])
    @card_block.update!(enabled: ActiveModel::Type::Boolean.new.cast(params[:enabled]))

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_card_path(@card_block.card) }
    end
  end
end
