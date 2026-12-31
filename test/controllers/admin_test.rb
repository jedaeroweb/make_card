require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  PASSWORD = "password-1".freeze

  setup do
    @super = create_admin("super@example.com", "super_administrator")
    @card = create_card(title: "봄 결혼식", place: "행복홀")
  end

  test "로그인해야 볼 수 있고, 로그인하면 보려던 화면으로 간다" do
    [admin_root_path, admin_cards_path, admin_card_path(@card), admin_admins_path, admin_admin_login_logs_path, edit_admin_profile_path].each do |path|
      get path
      assert_redirected_to new_user_session_path
    end
    delete admin_card_path(@card)
    assert_redirected_to new_user_session_path
    assert Card.exists?(@card.id)

    get admin_cards_path
    log_in "Super@Example.com "
    assert_redirected_to admin_cards_path
    assert_equal "127.0.0.1", @super.admin_login_logs.last.client_ip

    delete destroy_user_session_path
    get admin_root_path
    assert_redirected_to new_user_session_path
    assert_equal 0, Session.count
  end

  test "비밀번호가 틀리거나 관리자가 아니거나 퇴사했으면 로그인할 수 없다" do
    User.create!(name: "회원", email: "member@example.com", password: PASSWORD)
    @super.update!(status: "R")
    [["super@example.com", "wrong"], ["member@example.com", PASSWORD], ["super@example.com", PASSWORD]].each do |email, password|
      log_in email, password
      assert_redirected_to new_user_session_path
      assert_predicate flash[:alert], :present?
    end
    assert_equal 0, Session.count
  end

  test "역할마다 할 수 있는 일이 다르다" do
    create_admin("reader@example.com", "reader")
    create_admin("cards@example.com", "administrator")

    log_in "reader@example.com"
    get admin_card_path(@card)
    assert_response :success
    assert_select "a[data-turbo-method=delete]", 0
    delete admin_card_path(@card)
    assert_response :forbidden
    [admin_admins_path, new_admin_admin_path, admin_admin_login_logs_path].each do |path|
      get path
      assert_response :forbidden
    end
    get admin_root_path
    assert_select "#main-menu a[href='#{admin_admins_path}']", 0
    delete destroy_user_session_path

    log_in "cards@example.com"
    get admin_admins_path
    assert_response :forbidden
    post admin_admins_path, params: { admin: { name: "몰래", email: "x@example.com", password: PASSWORD, role_id: Role.first.id } }
    assert_response :forbidden
    delete admin_card_path(@card)
    assert_redirected_to admin_cards_path
  end

  test "카드를 찾고, 지우면 안의 내용까지 지운다" do
    other = create_card(title: "100% 돌잔치")
    log_in "super@example.com"

    { "행복" => [@card], "100%" => [other], "%" => [other], "_" => [], @card.token => [@card] }.each do |word, cards|
      get admin_cards_path(search_word: word)
      assert_equal cards.map(&:title), css_select("#card_list tbody td:nth-child(2) a").map(&:text), word
    end
    get admin_cards_path(per_page: 10)
    assert_select "select[name=per_page] option[selected][value='10']"

    contents = @card.card_blocks.map(&:blockable)
    delete admin_card_path(@card)
    contents.each { |content| assert_not content.class.exists?(content.id) }
    assert_equal [other], Card.where(id: [@card.id, other.id]).to_a
    assert_equal CardBlock::TYPES.size, other.card_blocks.count
  end

  test "관리자를 등록하고 고치고 지운다" do
    log_in "super@example.com"
    role = Role.find_by!(role: "reader")

    post admin_admins_path, params: { admin: admin_values(role, password: "short") }
    assert_response :unprocessable_content
    assert_select "#error_explanation li", 1
    assert_equal 1, Admin.count

    post admin_admins_path, params: { admin: admin_values(role) }
    admin = Admin.last
    assert_equal ["새 관리자", "new@example.com", "reader"], [admin.name, admin.email, admin.role.role]
    assert User.authenticate_by(email: "new@example.com", password: PASSWORD)

    post admin_admins_path, params: { admin: admin_values(role) }
    assert_response :unprocessable_content

    # 비밀번호를 비우면 그대로 두고, 퇴사로 바꾸면 로그인이 끊긴다
    admin.user.sessions.create!
    patch admin_admin_path(admin), params: { admin: admin_values(role, password: "", status: "R") }
    assert_redirected_to admin_admins_path
    assert User.authenticate_by(email: "new@example.com", password: PASSWORD)
    assert_empty admin.user.sessions.reload

    delete admin_admin_path(admin)
    assert_not admin.reload.enable?
    post admin_admins_path, params: { admin: admin_values(role) }
    assert_redirected_to admin_admins_path
  end

  test "입력 오류와 페이지 넘김도 화면 언어로 나온다" do
    log_in "super@example.com"
    11.times { |i| create_card(title: "card #{i}") }

    (I18n.available_locales - [:ko]).each do |locale|
      post admin_admins_path(locale: locale), params: { admin: { name: "", email: "super@example.com", password: "short", status: "H", role_id: "" } }
      assert_select "#error_explanation li", minimum: 4
      assert_no_match(/\p{Hangul}/, css_select("#error_explanation").text)
      get admin_cards_path(locale: locale, per_page: 10)
      assert_no_match(/\p{Hangul}/, css_select(".pagination").text)
    end
  end

  test "역할 이름은 화면 언어를 따른다" do
    log_in "super@example.com"
    { "ko" => "최고관리자", "en" => "Super administrator", "zh-CN" => "超级管理员",
      "ja" => "最高管理者", "de" => "Hauptadministrator", "es" => "Superadministrador", "fr" => "Super administrateur" }.each do |locale, title|
      get admin_admins_path(locale: locale)
      assert_equal title, css_select("#admin_list tbody td:nth-child(3)").text
      assert_equal title, css_select("#admin-info small").text
    end
  end

  test "자기 역할과 상태는 바꾸거나 지울 수 없다" do
    log_in "super@example.com"
    reader = Role.find_by!(role: "reader")

    [{ role_id: reader.id }, { status: "R" }].each do |change|
      patch admin_admin_path(@super), params: { admin: { name: "나", email: "super@example.com", password: "" }.merge(change) }
      assert_response :unprocessable_content
    end
    delete admin_admin_path(@super)
    @super = Admin.find(@super.id)
    assert_equal ["super_administrator", "H", true], [@super.role.role, @super.status, @super.enable]
  end

  test "내 정보를 바꾸려면 현재 비밀번호가 필요하고, 비밀번호가 바뀌면 다른 로그인이 끊긴다" do
    log_in "super@example.com"
    other = @super.user.sessions.create!
    values = { name: "새 이름", email: "super@example.com", password: "password-2", phone: "" }

    patch admin_profile_path, params: { admin: values.merge(current_password: "wrong") }
    assert_response :unprocessable_content
    assert_equal "super", @super.reload.name

    patch admin_profile_path, params: { admin: values.merge(current_password: PASSWORD) }
    assert_redirected_to edit_admin_profile_path
    assert User.authenticate_by(email: "super@example.com", password: "password-2")
    assert_not Session.exists?(other.id)
    get admin_root_path
    assert_response :success
  end

  test "관리자 화면은 번역이 빠지지 않고 검색에 나오지 않는다" do
    log_in "super@example.com"
    I18n.available_locales.each do |locale|
      [admin_root_path, admin_cards_path, admin_card_path(@card), admin_admins_path, new_admin_admin_path, edit_admin_admin_path(@super),
       admin_admin_login_logs_path, edit_admin_profile_path].each do |path|
        get path, params: { locale: locale }
        assert_response :success
        assert_select ".translation_missing", 0
        assert_not response.body.match?(/translation missing/i), path
        # 카드와 관리자의 이름은 한글 그대로이고, 언어 선택에는 늘 "한국어"가 있다
        unless locale == :ko
          text = css_select("title, #main-menu, #admin-header, main form, main thead, main h2, main button").text
          assert_equal [], text.gsub("봄 결혼식", "").scan(/\p{Hangul}+/), "#{locale} #{path}"
        end
        assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"]
      end
    end

    files = I18n.available_locales.map { |locale| YAML.load_file(Rails.root.join("config/locales/site.admin.#{locale}.yml"))[locale.to_s] }
    files.each { |file| assert_equal key_names(files.first), key_names(file) }
  end

  private

  def key_names(hash)
    hash.flat_map { |key, value| value.is_a?(Hash) ? key_names(value).map { |name| "#{key}.#{name}" } : [key.to_s] }.sort
  end

  def create_admin(email, role)
    admin = Admin.new
    saved = admin.save_with_account({ name: email[/\w+/], email: email, password: PASSWORD, role_id: Role.find_by!(role: role).id })
    assert saved, admin.errors.full_messages.to_s
    Admin.find(admin.id)
  end

  def admin_values(role, **changes)
    { name: "새 관리자", phone: "", registration_date: "2026-12-31", status: "H", role_id: role.id,
      email: "new@example.com", password: PASSWORD, **changes }
  end

  def log_in(email, password = PASSWORD)
    post user_session_path, params: { user: { email: email, password: password, remember_me: "0" } }
  end
end
