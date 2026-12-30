require "test_helper"

class SectionSpacingTest < ActiveSupport::TestCase
  test "범위를 벗어난 값은 맞추고 0과 모르는 값은 버린다" do
    values = { "margin_top" => "500", "margin_left" => "500", "padding_top" => "12",
               "padding_right" => "-3", "padding_bottom" => "0", "padding_left" => "abc", "color" => "1" }

    assert_equal({ "margin_top" => 100, "margin_left" => 60, "padding_top" => 12 }, SectionSpacing.clean(values))
  end
end
