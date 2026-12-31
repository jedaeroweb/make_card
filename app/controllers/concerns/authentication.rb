# 관리자 로그인. Rails 8 기본 인증을 바탕으로 하고, 할 수 있는 일은 CanCan(AdminAbility)이 정한다
module Authentication
  extend ActiveSupport::Concern

  REMEMBER_FOR = 1.month

  included do
    helper_method :current_admin, :admin_signed_in?
  end

  private

  def current_user
    resume_session&.user
  end

  # 퇴사, 휴직, 삭제된 관리자의 로그인은 남아 있어도 쓰지 못한다
  def current_admin
    admin = current_user&.admin
    admin if admin&.working?
  end

  def admin_signed_in?
    current_admin.present?
  end

  def require_admin
    return if admin_signed_in?

    session[:user_return_to] = request.fullpath if request.get?
    redirect_to new_user_session_path, alert: t("admin.sessions.login_first")
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  def find_session_by_cookie
    Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
  end

  # remember 가 아니면 브라우저를 닫을 때 로그인이 풀린다.
  def start_new_session_for(user, remember: false)
    clear_browser_session
    user.sessions.create!(user_agent: request.user_agent.to_s.first(255), ip_address: request.remote_ip).tap do |new_session|
      Current.session = new_session
      cookie = { value: new_session.id, httponly: true, same_site: :lax, secure: request.ssl? }
      cookie[:expires] = REMEMBER_FOR.from_now if remember
      cookies.signed[:session_id] = cookie
    end
  end

  def terminate_session
    resume_session&.destroy
    Current.session = nil
    cookies.delete(:session_id)
    clear_browser_session
  end

  def clear_browser_session
    locale = session[:locale]
    reset_session
    session[:locale] = locale if locale
  end
end
