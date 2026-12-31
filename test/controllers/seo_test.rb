require "test_helper"

class SeoTest < ActionDispatch::IntegrationTest
  PAGES = %w[/ /cards/new /manual /faqs].freeze
  LOCALES = I18n.available_locales.map(&:to_s)

  test "public pages have their own title, description and address in every language" do
    titles = []
    PAGES.product(LOCALES).each do |page, locale|
      path = LocalePaths.localize(page, locale)
      get path

      assert_response :success, path
      assert_select "html[lang=?]", locale
      assert_select "h1", 1, path
      assert_select "link[rel=canonical][href=?]", "http://www.example.com#{path}"
      assert_select "link[rel=alternate][hreflang]", LOCALES.size + 1
      assert_select "link[hreflang=?][href=?]", "x-default", "http://www.example.com#{page}"
      assert_select "meta[name=description]", 1
      assert_select "meta[property='og:image'][content=?]", "http://www.example.com/og/#{locale}.png"
      assert_path_exists Rails.public_path.join("og/#{locale}.png")
      assert_select "meta[name=robots][content*=noindex]", 0
      assert_no_match(/translation missing|translation_missing|%\{/i, response.body, path)
      titles << css_select("title").text
    end
    assert_equal titles.uniq, titles
  end

  test "menus link to the pages in the current language" do
    get "/ch/faqs"

    ["/ch", "/ch/cards/new", "/ch/manual", "/ch/faqs"].each do |path|
      assert_select ".site-nav a[href=?]", path
      assert_select ".site-drawer-nav a[href=?]", path
    end
    assert_select ".site-nav a[aria-current=page]", 1
    assert_select ".site-language-options a[href=?]", "/fr/faqs"
  end

  test "the site name is translated in the header, title and share data" do
    { "/" => "제대로 카드제작", "/en" => "MakeCard", "/ja" => "カードメーカー", "/ch" => "卡片制作",
      "/fr" => "Créateur de cartes", "/es" => "Creador de tarjetas", "/de" => "Kartenmacher" }.each do |path, name|
      get path
      assert_select ".site-brand-text", name
      assert css_select("title").text.end_with?(" | #{name}"), path
      assert_select "meta[property='og:site_name'][content=?]", name
    end
  end

  test "structured data matches the questions on the page" do
    get "/en/faqs"

    data = css_select("script[type='application/ld+json']").map { |script| JSON.parse(script.text) }
    faq = data.find { |item| item["@type"] == "FAQPage" }
    assert_equal css_select(".faq-item summary span").map(&:text), faq["mainEntity"].map { |item| item["name"] }
    assert_equal css_select(".faq-item p").map(&:text), faq["mainEntity"].map { |item| item.dig("acceptedAnswer", "text") }
    assert data.any? { |item| item["@type"] == "BreadcrumbList" }
  end

  test "old language addresses move to the new ones" do
    get "/?locale=en"
    assert_redirected_to "/en"
    assert_response :moved_permanently

    get "/cards/new?locale=zh-CN&a=1"
    assert_redirected_to "/ch/cards/new?a=1"

    get "/en/faqs?locale=xx"
    assert_redirected_to "/en/faqs"

    get "/ko/faqs"
    assert_redirected_to "/faqs"
  end

  test "the chosen language is kept on the card pages" do
    card = create_card
    get "/fr/cards/new"
    get edit_card_path(card)

    assert_select "html[lang=fr]"
    assert_select ".site-nav a[href=?]", "/fr/manual"
    assert_select ".site-language-options a[href=?]", "/cards/#{card.id}/edit?locale=de"
  end

  test "cards stay out of search but have a link preview" do
    card = create_card(title: "우리 결혼해요", event_time: Time.zone.local(2027, 5, 1, 13, 0), place: "행복홀")

    [card_path(card.token), card_path(card.token, preview: 1)].each do |path|
      get path
      assert_select ".card-frame", 1
      assert_select ".site-nav, .site-footer", 0
      assert_select "meta[name=robots][content*=noindex]", 1
      assert_select "title", "우리 결혼해요"
      assert_select "meta[property='og:title'][content=?]", "우리 결혼해요"
      assert_select "meta[property='og:description'][content=?]", "2027년 5월 1일 오후 1시 · 행복홀"
      assert_select "link[rel=canonical]", 0
    end

    get edit_card_path(card)
    assert_select "meta[name=robots][content*=noindex]", 1
  end

  test "the link preview uses a visible photo and leaves out hidden details" do
    card = create_card(place: "행복홀")
    card.set_main_field_visible("place", false)
    card.save!
    block = block_of(card, "CardPicture")
    block.blockable.update!(picture: file_fixture("sample.png").open)

    get card_path(card.token)
    assert_select "meta[property='og:image'][content=?]", "http://www.example.com#{block.blockable.picture.url}"
    assert_select "meta[property='og:description'][content*=행복홀]", 0

    block.update!(enabled: false)
    get card_path(card.token)
    assert_select "meta[property='og:image'][content=?]", "http://www.example.com/og/ko.png"
  end

  test "sitemap lists every public page in every language and no cards" do
    card = create_card
    Dir.mktmpdir do |dir|
      sitemap = SitemapGenerator::Sitemap
      sitemap.public_path = dir
      sitemap.verbose = false
      load Rails.root.join("config/sitemap.rb")

      xml = Nokogiri::XML(Zlib::GzipReader.open("#{dir}/sitemap.xml.gz", &:read)).remove_namespaces!
      expected = PAGES.product(LOCALES).map { |page, locale| "https://card.jedaeroweb.co.kr#{LocalePaths.localize(page, locale).chomp("/")}" }
      assert_equal expected.sort, xml.xpath("//url/loc").map { |loc| loc.text.chomp("/") }.sort
      assert_equal [LOCALES.size + 1], xml.xpath("//url").map { |url| url.xpath("link").size }.uniq
      assert_empty xml.xpath("//lastmod")
      assert_no_match(%r{/cards/(#{card.id}|#{card.token})\b}, xml.to_s)
    ensure
      sitemap&.reset!
    end
  end
end
