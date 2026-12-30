# 언어 선택과 검색엔진용 정보(제목, 설명, 대표 주소, 언어별 주소, 공유 이미지)
module Seo
  extend ActiveSupport::Concern

  # 검색에 나올 화면과 seo.* 번역 이름. 주소에 언어가 들어간다.
  # 나머지(개인 카드, 편집 화면 등)는 모두 noindex 이고 언어를 세션으로 정한다
  PUBLIC_PAGES = { "home#index" => :home, "faqs#index" => :faqs, "manuals#show" => :manual, "cards#new" => :new_card }.freeze

  OG_LOCALES = { "ko" => "ko_KR", "en" => "en_US", "ja" => "ja_JP", "zh-CN" => "zh_CN",
                 "fr" => "fr_FR", "es" => "es_ES", "de" => "de_DE" }.freeze

  included do
    around_action :switch_locale
    helper_method :default_meta_tags, :public_page
  end

  private

  def public_page
    PUBLIC_PAGES["#{controller_path}##{action_name}"]
  end

  def switch_locale(&action)
    return redirect_to(path_without_locale_param, status: :moved_permanently) if old_locale_address?

    requested = LocalePaths.locale_for(params[:locale])
    requested ||= LocalePaths.locale_for(session[:locale]) unless public_page
    locale = requested || I18n.default_locale.to_s

    session[:locale] = locale
    I18n.with_locale(locale, &action)
  end

  # 예전 ?locale=en 주소는 /en 으로 옮긴다
  def old_locale_address?
    public_page && (request.get? || request.head?) && request.query_parameters.key?("locale")
  end

  def path_without_locale_param
    query = request.query_parameters.except("locale")
    locale = LocalePaths.locale_for(request.query_parameters["locale"]) || LocalePaths.locale_for(request.path_parameters[:locale])
    [LocalePaths.localize(request.path, locale), query.to_query.presence].compact.join("?")
  end

  def default_meta_tags
    if public_page
      public_meta_tags
    elsif controller_path == "cards" && action_name == "show"
      card_meta_tags
    else
      { title: t("nav.brand"), noindex: true }
    end
  end

  def public_meta_tags
    title = t("seo.#{public_page}.title")
    description = t("seo.#{public_page}.description")
    canonical = localized_url(I18n.locale)
    alternates = I18n.available_locales.to_h { |locale| [locale.to_s, localized_url(locale)] }
    current = I18n.locale.to_s

    {
      site: t("nav.brand"), title: title, reverse: true, separator: "|",
      description: description, canonical: canonical,
      alternate: alternates.merge("x-default" => alternates[I18n.default_locale.to_s]),
      og: { title: title, description: description, url: canonical, type: "website", site_name: t("nav.brand"),
            image: { _: default_share_image, width: 1200, height: 630 },
            locale: { _: OG_LOCALES[current], alternate: OG_LOCALES.except(current).values } },
      twitter: { card: "summary_large_image", title: title, description: description, image: default_share_image }
    }
  end

  # 카드는 개인 초대장이라 검색에는 나오지 않게 하고, 링크를 보냈을 때의 미리보기만 넣는다
  def card_meta_tags
    title = @card.title
    description = helpers.card_share_description(@card)
    picture = helpers.card_share_picture(@card)
    image = picture ? URI.join(request.base_url, picture).to_s : default_share_image

    {
      title: title, description: description, noindex: true,
      og: { title: title, description: description, type: "website", site_name: t("nav.brand"), image: image },
      twitter: { card: "summary_large_image", title: title, description: description, image: image }
    }
  end

  def localized_url(locale)
    request.base_url + LocalePaths.localize(request.path, locale)
  end

  # 사이트 이름이 적힌 언어별 이미지. nav.brand 를 바꾸면 public/og 의 그림도 바꿔야 한다
  def default_share_image
    "#{request.base_url}/og/#{I18n.locale}.png"
  end
end
