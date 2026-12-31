require "net/http"

# 카드를 인터넷이나 이 서버 없이도 열리는 ZIP 으로 묶는다. 모든 경로가 상대 경로라 다른 서버의 어느 폴더에 올려도 된다.
#   index.html, css/, fonts/, images/photo/, images/gallery/, images/map/, images/content/, js/
class CardArchive
  # 이 브라우저 이름으로 요청해야 Google Fonts 가 woff2 를 준다
  USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36".freeze
  MAP_WIDTH = 420 # 카드 최대 너비
  CHARS_PER_REQUEST = 300 # 글자를 주소에 넣어 보내므로 나눠 요청한다

  # html 은 cards/download 를 그린 것, site_url 은 파일로 담지 못한 주소를 이어 붙일 사이트 주소
  def initialize(card, html, site_url:)
    @card = card
    @document = Nokogiri::HTML5(html)
    @site_url = site_url
    @files = {}
  end

  def to_zip
    add_stylesheet
    add_maps
    add_countdown
    add_font
    localize("img", "src")
    localize("a", "href")
    @files["index.html"] = @document.to_html

    Zip::OutputStream.write_buffer do |zip|
      @files.each do |path, data|
        zip.put_next_entry(path)
        zip.write(data)
      end
    end.string
  end

  def self.http_get(url, user_agent: USER_AGENT)
    uri = URI(url)
    response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
      http.get(uri.request_uri, "User-Agent" => user_agent)
    end
    raise "#{uri.host}: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

  private

  def add_stylesheet
    @files["css/card.css"] = Rails.application.assets_manifest.find_sources("application.css").first
  end

  # 남은 시간은 열어 볼 때마다 달라져 스크립트가 필요하다. file:// 로도 열리도록 모듈이 아닌 파일로 넣는다
  def add_countdown
    return if @document.at_css("[data-countdown]").nil?

    source = Rails.root.join("app/javascript/countdown.js").read.sub("export function", "function")
    @files["js/countdown.js"] = "#{source}\ndocument.querySelectorAll(\"[data-countdown]\").forEach(startCountdown)\n"
    @document.at_css("body").add_child('<script src="js/countdown.js"></script>')
    @dynamic_characters = "0123456789D-+AY"
  end

  # 지도 자리(cards/_map)에 지도 이미지를 넣는다. 만들지 못하면 자리를 뺀다
  def add_maps
    @document.css("[data-map-image]").each do |figure|
      map = Map.find(figure["data-map-image"])
      path = "images/map/#{map.id}.webp"
      point = map_point(map)
      @files[path] = StaticMap.render(*(point || StaticMap::DEFAULT_CENTER), width: MAP_WIDTH, height: figure["data-height"].to_i,
                                                                             zoom: point ? StaticMap::ZOOM : StaticMap::DEFAULT_ZOOM)
      figure.at_css("[data-map-pin]").remove unless point
      figure.at_css("img")["src"] = path
    rescue StandardError => error
      Rails.logger.warn("card archive: map not included: #{error.class} #{error.message}")
      figure.remove
    end
  end

  # 위치를 정하지 않았거나 주소로 찾지 못하면 nil
  def map_point(map)
    return [map.latitude.to_f, map.longitude.to_f] if map.latitude.present? && map.longitude.present?

    return if @card.address.blank?

    place = KakaoAddressService.search(@card.address)["documents"]&.first
    [place["y"].to_f, place["x"].to_f] if place
  rescue StandardError => error
    Rails.logger.warn("card archive: address lookup failed: #{error.class} #{error.message}")
    nil
  end

  # 올린 이미지를 가리키는 주소를 파일로 담고 상대 경로로 바꾼다
  def localize(tag, attribute)
    @document.css("#{tag}[#{attribute}]").each do |node|
      url = node[attribute]
      node[attribute] = image_path(url) || (url.start_with?("/") ? URI.join(@site_url, url).to_s : url)
    end
  end

  def image_path(url)
    @image_paths ||= {}
    @image_paths.fetch(url) { @image_paths[url] = add_image(url) }
  end

  def add_image(url)
    name, data = uploaded_image(url) || content_image(url)
    return if data.blank?

    type = Marcel::MimeType.for(StringIO.new(data))
    "#{name}.#{type.delete_prefix("image/").sub("jpeg", "jpg").sub("svg+xml", "svg")}".tap { |path| @files[path] = data }
  rescue StandardError => error
    Rails.logger.warn("card archive: #{url} not included: #{error.class} #{error.message}")
    nil
  end

  def uploaded_image(url)
    name, uploader = uploads[url]
    [name, uploader.read] if name
  end

  # 본문에 붙여 넣은 이미지(Active Storage)
  def content_image(url)
    signed_id = url[%r{/rails/active_storage/(?:blobs|representations)/(?:redirect/|proxy/)?([^/]+)/}, 1]
    blob = ActiveStorage::Blob.find_signed(signed_id) if signed_id
    ["images/content/#{blob.id}", blob.download] if blob&.image?
  end

  # 화면에 나오는 주소 => [파일 이름, 업로더]
  def uploads
    @uploads ||= @card.card_blocks.map(&:blockable).each_with_object({}) do |item, result|
      case item
      when CardPicture then add_upload(result, "images/photo/#{item.id}", item.picture)
      when Gallery then item.gallery_pictures.each { |picture| add_upload(result, "images/gallery/#{picture.id}", picture.picture) }
      end
    end
  end

  def add_upload(result, name, uploader)
    return if uploader.blank?

    result[uploader.url] = [name, uploader]
    result[uploader.medium_thumb.url] = ["#{name}_thumb", uploader.medium_thumb]
    result[uploader.large_thumb.url] = ["#{name}_large", uploader.large_thumb]
  end

  # 고른 글꼴에서 카드에 쓰인 글자만 담는다. 받지 못하면 인터넷에서 불러오게 둔다
  def add_font
    font = Card::FONTS[@card.font_family] or return
    url = ApplicationController.helpers.font_url(font)

    @files["css/fonts.css"] = begin
      font_css(url)
    rescue StandardError => error
      Rails.logger.warn("card archive: font not included: #{error.class} #{error.message}")
      %(@import url("#{url}");)
    end
  end

  def font_css(url)
    fonts = {}
    css = characters.each_slice(CHARS_PER_REQUEST).map do |chars|
      self.class.http_get("#{url}&text=#{ERB::Util.url_encode(chars.join)}").force_encoding("UTF-8").gsub(%r{url\((https://fonts\.gstatic\.com/[^)]+)\)}) do
        path = "fonts/#{@card.font_family}-#{fonts.size + 1}.woff2"
        fonts[path] = self.class.http_get($1)
        "url(../#{path})"
      end
    end
    @files.merge!(fonts)
    css.join("\n")
  end

  def characters
    @document.xpath("//body//text()[not(parent::style)]").map(&:text).push(@dynamic_characters.to_s).join.gsub(/[[:space:]]/, "").chars.uniq.sort
  end
end
