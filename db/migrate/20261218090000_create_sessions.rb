# 로그인 기록. SQLite 에서 만든 schema.rb 를 MySQL 에 불러오면 외래키의 형식이 달라 멈추므로 외래키 없이 쓴다
class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions do |t|
      t.references :user, null: false
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end
  end
end
