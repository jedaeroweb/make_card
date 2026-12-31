# 값이 없으면(nil) 기존 모양 그대로 보인다
class AddStylesToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :title_color, :string
    add_column :cards, :title_size, :integer
    add_column :cards, :title_align, :string
    add_column :cards, :event_time_color, :string
    add_column :cards, :event_time_size, :integer
    add_column :cards, :event_time_align, :string
    # 행사 일시를 보여 주는 모양(Card::EVENT_TIME_STYLES)과 시각까지 보일지
    add_column :cards, :event_time_style, :string
    add_column :cards, :event_time_clock, :boolean, default: true, null: false
  end
end
