# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end


Card.create!(title: "test", event_time: "2026-10-26 12:23:12", place: '결혼식장', zipcode: '1234', address: 'ㄴㅁㅇㅎㅁㄴㅇㅎㄴㅁㅇㅎ')

# 관리자의 역할
%w[super_administrator administrator reader].each do |name|
  Role.find_or_create_by!(role: name) { |role| role.title = I18n.t("admin.roles.#{name}") }
end

# 시험용 사용자와 관리자. 비밀번호가 여기 적혀 있으므로 운영에는 넣지 않는다. 운영의 첫 관리자는 bin/rails admin:create 로 만든다
unless Rails.env.production?
  [
    { email: 'user1@jedaeroweb.co.kr', name: '사용자1', phone: '111-1111' },
    { email: 'user2@jedaeroweb.co.kr', name: '사용자2', phone: '222-2222' },
    { email: 'user3@jedaeroweb.co.kr', name: '사용자3', phone: '333-3333' },
    { email: 'user4@jedaeroweb.co.kr', name: '사용자4', phone: '444-4444' }
  ].each do |attributes|
    User.find_or_create_by!(email: attributes[:email]) { |user| user.assign_attributes(attributes.merge(password: 'a1234567')) }
  end

  # user1 로 로그인하면 최고관리자다
  admin = Admin.find_or_create_by!(name: '잠자는-사자') { |record| record.role = Role.find_by!(role: 'super_administrator') }
  UserAdmin.find_or_create_by!(user: User.find_by!(email: 'user1@jedaeroweb.co.kr'), admin: admin)
end
