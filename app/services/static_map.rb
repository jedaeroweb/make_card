# 한 지점을 가운데에 둔 지도 이미지(WebP). 카드 지도와 같은 OpenStreetMap 조각을 이어 붙인다.
# 이용 규칙에 따라 필요한 조각만 받아 일주일 동안 다시 쓰고, 이미지를 보여 주는 곳에 출처를 적는다
class StaticMap
  TILE = 256
  ZOOM = 16
  # 위치를 정하지 않았을 때 보여 줄 곳. leaflet_loader.js 와 같은 값
  DEFAULT_CENTER = [37.5665, 126.9780].freeze
  DEFAULT_ZOOM = 16
  # 규칙상 서비스를 알아볼 수 있는 이름이어야 한다. 운영에서는 사이트 주소나 연락처를 넣어 둔다
  USER_AGENT = ENV.fetch("MAP_USER_AGENT", "CardArchive/1.0 (static map image)").freeze

  def self.render(latitude, longitude, width:, height:, zoom: ZOOM)
    tiles = 2**zoom
    radians = latitude * Math::PI / 180
    left = ((longitude + 180) / 360.0 * tiles * TILE - width / 2.0).round
    top = ((1 - Math.asinh(Math.tan(radians)) / Math::PI) / 2 * tiles * TILE - height / 2.0).round

    columns = (left.div(TILE)..(left + width - 1).div(TILE)).to_a
    rows = (top.div(TILE)..(top + height - 1).div(TILE)).to_a
    images = rows.product(columns).map { |y, x| tile(zoom, x % tiles, y) }

    Vips::Image.arrayjoin(images, across: columns.size)
               .crop(left - columns.first * TILE, top - rows.first * TILE, width, height)
               .webpsave_buffer(Q: 90)
  end

  def self.tile(zoom, x, y)
    data = Rails.cache.fetch("map_tile/#{zoom}/#{x}/#{y}", expires_in: 1.week) do
      CardArchive.http_get("https://tile.openstreetmap.org/#{zoom}/#{x}/#{y}.png", user_agent: USER_AGENT)
    end
    image = Vips::Image.new_from_buffer(data, "").colourspace(:srgb)
    image.has_alpha? ? image.flatten : image
  end
  private_class_method :tile
end
