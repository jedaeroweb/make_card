module PagesHelper
  # 지금 언어의 주소. 공개 화면(홈, 카드 만들기, 사용법, 질문)으로 가는 링크에 쓴다
  def localized(path)
    LocalePaths.localize(path, I18n.locale)
  end

  # [이름, 주소] 위쪽 메뉴와 모바일 메뉴가 함께 쓴다
  def nav_links
    [
      [t("nav.home"), localized(root_path)],
      [t("nav.new_card"), localized(new_card_path)],
      [t("nav.manual"), localized(manual_path)],
      [t("nav.faqs"), localized(faqs_path)]
    ]
  end

  def language_path(locale)
    public_page ? LocalePaths.localize(request.path, locale) : url_for(locale: locale)
  end

  # 목록으로 된 안내 문구. 장수, 용량, 글꼴 수는 실제 설정값을 넣는다
  def page_items(key)
    I18n.t(key, deep_interpolation: true, **page_values)
  end

  def page_values
    { pictures: Gallery::MAX_PICTURES, size: number_to_human_size(ImageSizeLimit::MAX), fonts: Card::FONTS.size }
  end

  def json_ld_script(data)
    tag.script(json_escape(data.to_json).html_safe, type: "application/ld+json")
  end

  def json_ld_for_site
    publisher = { "@type": "Organization", name: "Jedaeroweb", url: "https://www.jedaeroweb.co.kr" }
    {
      "@context": "https://schema.org",
      "@graph": [
        { "@type": "WebSite", name: t("nav.brand"), alternateName: "MakeCard", url: request.base_url + localized("/"),
          description: t("seo.home.description"), inLanguage: I18n.locale.to_s, publisher: publisher },
        { "@type": "WebApplication", name: t("nav.brand"), url: request.base_url + localized("/"),
          description: t("seo.home.description"), applicationCategory: "DesignApplication", operatingSystem: "Web",
          image: "#{request.base_url}/icon.png", publisher: publisher }
      ]
    }
  end

  def json_ld_for_faqs(items)
    {
      "@context": "https://schema.org",
      "@type": "FAQPage",
      inLanguage: I18n.locale.to_s,
      mainEntity: items.map do |item|
        { "@type": "Question", name: item[:q], acceptedAnswer: { "@type": "Answer", text: item[:a] } }
      end
    }
  end

  def json_ld_for_breadcrumb(name)
    links = [[t("nav.home"), localized("/")], [name, request.path]]
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: links.each.with_index(1).map do |(text, path), position|
        { "@type": "ListItem", position: position, name: text, item: request.base_url + path }
      end
    }
  end
end
