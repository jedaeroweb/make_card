namespace :images do
  # WebP 로 바꾸기 전에 올린 이미지
  old_images = lambda do
    [CardPicture, GalleryPicture].flat_map { |model| model.where.not(picture: [nil, ""]).where.not("picture LIKE ?", "%.webp").to_a }
  end

  desc "예전에 올린 JPG 이미지를 WebP 로 바꾼다. 예전 파일은 지우지 않는다"
  task to_webp: :environment do
    failed = 0
    uploaders = [CardPicture, GalleryPicture].map { |model| model.uploaders[:picture] }
    uploaders.each { |uploader| uploader.remove_previously_stored_files_after_update = false }
    images = old_images.call
    images.each do |image|
      File.open(image.picture.path) { |file| image.picture = file }
      raise image.picture_processing_error || image.picture_integrity_error if image.picture_processing_error || image.picture_integrity_error

      image.save!(validate: false, touch: false)
    rescue StandardError => e
      failed += 1
      puts "실패: #{image.class.name} #{image.id} - #{e.message}"
    end
    puts "변환 #{images.size - failed}장, 실패 #{failed}장"
  ensure
    uploaders&.each { |uploader| uploader.remove_previously_stored_files_after_update = true }
  end

  desc "WebP 로 바꾼 이미지의 예전 JPG 파일을 지운다. to_webp 결과를 확인한 뒤에 쓴다"
  task delete_old_jpg: :environment do
    old_files = [CardPicture, GalleryPicture].flat_map { |model| model.where("picture LIKE ?", "%.webp").to_a }.flat_map do |image|
      [image.picture, *image.picture.versions.values].flat_map do |file|
        next [] unless File.exist?(file.path)

        # 운영 서버에서는 바꿀 때 이름 뒤에 임의 문자열이 하나 더 붙는다
        [/\.webp\z/, /_\h{20}\.webp\z/].filter_map { |ending| file.path.sub(ending, ".jpg") if file.path.match?(ending) }
                                         .select { |old| File.exist?(old) }
      end
    end
    File.delete(*old_files)
    puts "예전 파일 #{old_files.size}개를 지웠습니다"
  end
end
