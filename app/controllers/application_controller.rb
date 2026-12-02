class ApplicationController < ActionController::Base
  around_action :switch_locale

  private

  def switch_locale(&action)
    requested = params[:locale].presence || session[:locale]
    locale = I18n.available_locales.map(&:to_s).include?(requested.to_s) ? requested.to_sym : I18n.default_locale

    session[:locale] = locale
    I18n.with_locale(locale, &action)
  end
end
