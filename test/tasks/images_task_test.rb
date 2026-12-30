require "test_helper"
require "rake"

class ImagesTaskTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks unless Rake::Task.task_defined?("images:to_webp")
    @image = CardPicture.create!
    @image.update!(picture: file_fixture("sample.png").open)
    @new_paths = paths(@image)
    # WebP 로 바꾸기 전의 상태로 만든다
    @old_paths = @new_paths.map { |path| path.sub(/webp\z/, "jpg") }
    @new_paths.zip(@old_paths) { |new, old| FileUtils.mv(new, old) }
    @image.update_columns(picture: "sample.JPG")
  end

  test "예전 이미지를 WebP 로 바꾸고 예전 파일은 따로 지울 때까지 남긴다" do
    run_task "images:to_webp"

    image = CardPicture.find(@image.id)
    assert_equal "sample.webp", image.picture.identifier
    assert paths(image).all? { |path| File.binread(path, 4, 8) == "WEBP" }
    assert @old_paths.all? { |path| File.exist?(path) }

    run_task "images:delete_old_jpg"

    assert @old_paths.none? { |path| File.exist?(path) }
    assert paths(image).all? { |path| File.exist?(path) }
  end

  test "운영 서버처럼 이름이 바뀌어도 예전 파일을 찾아 지운다" do
    original_env = Rails.env
    begin
      Rails.env = "production"
      run_task "images:to_webp"
    ensure
      Rails.env = original_env
    end

    assert_match(/\Asample_\h{20}\.webp\z/, CardPicture.find(@image.id).picture.identifier)
    run_task "images:delete_old_jpg"

    assert @old_paths.none? { |path| File.exist?(path) }
    assert paths(@image).all? { |path| File.exist?(path) }
  end

  test "파일이 없는 이미지는 건너뛰고 기록을 그대로 둔다" do
    FileUtils.rm(@old_paths)

    assert_match "실패 1장", run_task("images:to_webp")
    assert_equal "sample.JPG", CardPicture.find(@image.id).picture.identifier
  end

  private

  def paths(image)
    picture = CardPicture.find(image.id).picture
    [picture, *picture.versions.values].map(&:path)
  end

  def run_task(name)
    capture_io { Rake::Task[name].execute }.first
  end
end
