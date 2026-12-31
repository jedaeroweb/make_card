namespace :admin do
  desc "최고관리자를 만든다: bin/rails admin:create EMAIL=메일 PASSWORD=비밀번호 NAME=이름 (빠진 것은 물어본다)"
  task create: :environment do
    require "io/console"

    role = Role.find_by(role: "super_administrator") || abort("역할이 없습니다. db/seeds.rb 의 역할을 먼저 넣어주세요.")
    ask = ->(name, label) { ENV[name].presence || (print("#{label}: ") || $stdin.gets.to_s.strip) }
    email = ask.call("EMAIL", "이메일")
    name = ENV["NAME"].presence || "관리자"
    password = ENV["PASSWORD"].presence || $stdin.getpass("비밀번호(8자 이상): ")

    admin = Admin.new
    if admin.save_with_account({ name: name, email: email, password: password, role_id: role.id })
      puts "관리자를 만들었습니다. /users/login 에서 로그인하세요."
    else
      abort admin.errors.full_messages.join("\n")
    end
  end
end
