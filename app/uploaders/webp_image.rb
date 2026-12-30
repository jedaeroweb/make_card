# 올린 이미지를 WebP 로 바꿔 저장한다. ImageMagick 은 WebP 없이 설치된 곳이 있어 libvips 를 쓴다
module WebpImage
  extend ActiveSupport::Concern

  EXTENSION = ".webp".freeze

  included do
    include CarrierWave::Vips
    # PDF, SVG 처럼 외부에서 받은 파일을 열기에 안전하지 않은 형식은 막는다
    ::Vips.block_untrusted(true) if ::Vips.respond_to?(:block_untrusted)

    process convert: "webp"
  end

  private

  # WebP 로 바꾸기 전에 올린 이미지는 .jpg 로 저장되어 있다
  def full_filename(for_file)
    name = super
    return name if for_file.blank? || File.extname(for_file) == EXTENSION

    "#{name.delete_suffix(EXTENSION)}.jpg"
  end
end
