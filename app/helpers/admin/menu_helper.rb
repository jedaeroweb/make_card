module Admin::MenuHelper
  # Lucide 아이콘 (ISC)
  FOOTER_ICONS = {
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/>',
    moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
    languages: '<path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    chevron_up: '<path d="m18 15-6-6-6 6"/>'
  }.freeze

  # 왼쪽 메뉴: 이름, 아이콘, 경로, 볼 수 있는지. 이름은 컨트롤러 이름과 같다
  def admin_menu_items
    [
      ["home", "dashboard", admin_root_path, true],
      ["cards", "mail", admin_cards_path, can?(:read, Card)],
      ["admins", "badge", admin_admins_path, can?(:read, Admin)],
      ["admin_login_logs", "history", admin_admin_login_logs_path, can?(:read, AdminLoginLog)]
    ].select(&:last)
  end

  def admin_time(time)
    time&.strftime("%Y-%m-%d %H:%M")
  end

  def admin_status_options
    Admin::STATUSES.map { |status| [t("admin.statuses.#{status}"), status] }
  end

  def footer_icon(name, size: 18, css: nil)
    tag.svg(FOOTER_ICONS.fetch(name).html_safe, xmlns: "http://www.w3.org/2000/svg", width: size, height: size,
            viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": 2, "stroke-linecap": "round",
            "stroke-linejoin": "round", class: css, "aria-hidden": true)
  end

  # 보던 화면은 그대로 두고 언어만 바꾸는 주소. 저장에 실패해 다시 그린 화면은 같은 주소로 열 수 없어 첫 화면으로 간다
  def admin_locale_path(code)
    path = request.get? || request.head? ? request.path : admin_root_path
    "#{path}?#{request.query_parameters.merge("locale" => code).to_query}"
  end
end
