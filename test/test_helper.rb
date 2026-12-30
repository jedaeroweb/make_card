ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# 테스트에서 올린 이미지가 실제 업로드(public/uploads)와 섞이거나 지우지 않게 따로 둔다
TEST_UPLOADS_ROOT = Rails.root.join("tmp/test_uploads/#{Process.pid}").to_s
CarrierWave.configure { |config| config.root = TEST_UPLOADS_ROOT }
Minitest.after_run { FileUtils.rm_rf(TEST_UPLOADS_ROOT) }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)
    # 나눠 돌리면 기록 번호가 겹치므로 업로드 폴더도 따로 쓴다
    parallelize_setup { |worker| CarrierWave.configure { |config| config.root = "#{TEST_UPLOADS_ROOT}/#{worker}" } }

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # 기본 요소(제목과 내용, 갤러리, 지도, 사진)가 들어 있는 카드
    def create_card(**attributes)
      Card.create!(title: "초대장", event_time: 1.month.from_now, place: "", zipcode: "", address: "", **attributes)
    end

    def block_of(card, type)
      card.card_blocks.reload.find { |block| block.blockable_type == type }
    end

    # 큰 파일을 만들지 않고 크기 제한을 시험한다
    def with_image_limit(bytes)
      original = ImageSizeLimit.instance_method(:size_range)
      ImageSizeLimit.define_method(:size_range) { 1..bytes }
      yield
    ensure
      ImageSizeLimit.define_method(:size_range, original)
    end

    # 화면에 나오는 순서. 메인은 "main", 나머지는 블록 id
    def section_ids(card)
      Card.find(card.id).sections.map { |section| section == :main ? "main" : section.id }
    end
  end
end
