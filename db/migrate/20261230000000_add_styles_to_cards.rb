# 값이 없으면(nil) 기존 모양 그대로 보인다
class AddStylesToCards < ActiveRecord::Migration[8.1]
  def change
    add_column :cards, :title_color, :string
    add_column :cards, :title_size, :integer
    add_column :cards, :title_align, :string
    add_column :cards, :event_time_color, :string
    add_column :cards, :event_time_size, :integer
    add_column :cards, :event_time_align, :string
  end
end
