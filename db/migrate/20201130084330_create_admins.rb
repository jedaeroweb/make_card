class CreateAdmins < ActiveRecord::Migration[6.0]
  def change
    create_table :admins do |t|
      t.string :name, null: false, limit: 60
      t.string :phone
      t.date :registration_date, null: false
      t.string :status, null: false, limit: 1, default: 'H'
      t.boolean :enable, null: false, default: true
      t.timestamps null: false
      # SQLite 에는 ENUM 이 없어서 CHECK 제약으로 값을 제한한다.
      t.check_constraint "status IN ('H', 'R', 'L')", name: 'admins_status_check'
    end
  end
end
