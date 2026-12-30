SitemapGenerator::Sitemap.default_host = "https://card.jedaeroweb.co.kr"

# 언어별 주소를 각각 <url>로 등록하고, 각 항목에 모든 언어의 hreflang 주소를 함께 넣는다.
# 페이지의 hreflang/canonical 과 같은 규칙(LocalePaths)을 쓴다.
# 카드는 개인 초대장이라 검색에 나오지 않게(noindex) 하므로 넣지 않는다.
SitemapGenerator::Sitemap.create(include_root: false) do
  host = SitemapGenerator::Sitemap.default_host

  add_localized = lambda do |path, **options|
    paths = I18n.available_locales.to_h { |locale| [locale.to_s, LocalePaths.localize(path, locale)] }
    alternates = paths.map { |locale, localized| { href: "#{host}#{localized}", lang: locale } }
    alternates << { href: "#{host}#{paths[I18n.default_locale.to_s]}", lang: "x-default" }

    # lastmod 를 비워 두지 않으면 매번 현재 시각이 들어가 검색엔진이 수정일을 믿지 않게 된다
    paths.each_value { |localized| add localized, lastmod: nil, alternates: alternates, **options }
  end

  add_localized.call root_path, priority: 1.0, changefreq: "weekly"
  add_localized.call new_card_path, priority: 0.9, changefreq: "monthly"
  add_localized.call manual_path, priority: 0.8, changefreq: "monthly"
  add_localized.call faqs_path, priority: 0.8, changefreq: "monthly"
end
