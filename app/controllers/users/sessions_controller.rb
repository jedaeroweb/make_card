class Users::SessionsController < ApplicationController
  include Authentication

  layout "admin/login"

  before_action :redirect_if_signed_in, only: [:new, :create]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { reject_login t("admin.sessions.rate_limited") }

  def new
  end

  def create
    credentials = params.expect(user: [:email, :password, :remember_me])
    user = User.authenticate_by(email: credentials[:email].to_s, password: credentials[:password].to_s)
    admin = user&.admin

    if admin.nil?
      reject_login t("admin.sessions.invalid")
    elsif !admin.working?
      reject_login t("admin.sessions.blocked.#{admin.login_block}")
    else
      return_to = session[:user_return_to]
      start_new_session_for user, remember: credentials[:remember_me] == "1"
      admin.admin_login_logs.create!(client_ip: request.remote_ip)
      redirect_to return_to || admin_root_path, status: :see_other
    end
  end

  def destroy
    terminate_session
    redirect_to new_user_session_path, notice: t("admin.sessions.signed_out"), status: :see_other
  end

  private

  def redirect_if_signed_in
    redirect_to admin_root_path if admin_signed_in?
  end

  def reject_login(message)
    redirect_to new_user_session_path, alert: message, status: :see_other
  end
end
