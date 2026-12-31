class Admin::AdminController < ApplicationController
  include Authentication

  layout "admin/application"

  before_action -> { response.set_header("X-Robots-Tag", "noindex, nofollow") }
  before_action :require_admin

  rescue_from CanCan::AccessDenied do
    render file: Rails.root.join("public/403.html"), status: :forbidden, layout: false
  end

  private

  def current_ability
    @current_ability ||= AdminAbility.new(current_admin)
  end
end
