class Admin::CardsController < Admin::AdminController
  include Admin::PerPage

  authorize_resource
  before_action :set_card, only: [:show, :destroy]

  def index
    cards = Card.search(params[:search_word])
    @card_count = cards.count
    @cards = paged(cards.order(id: :desc))
  end

  def show
  end

  def destroy
    @card.destroy_with_contents
    redirect_to admin_cards_path, status: :see_other, notice: t("flash.card_deleted")
  end

  private

  def set_card
    @card = Card.find(params[:id])
  end
end
