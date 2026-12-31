class Admin::HomeController < Admin::AdminController
  def index
    authorize! :read, Card

    now = Time.current
    @counts = {
      total: Card.count,
      today: Card.where(created_at: now.all_day).count,
      week: Card.where(created_at: 6.days.ago.beginning_of_day..).count,
      upcoming: Card.where(event_time: now..).count
    }
    @recent_cards = Card.order(id: :desc).limit(5)
    @upcoming_cards = Card.where(event_time: now..).order(:event_time, :id).limit(5)
  end
end
