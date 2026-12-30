# 카드 영역(블록, 메인)의 여백 값. 단위는 px
# 카드의 section_spacing 이 공통값이고, 영역마다 공통값과 다르게 정한 값만 따로 저장한다
module SectionSpacing
  KINDS = %w[margin padding].freeze
  SIDES = %w[top right bottom left].freeze
  KEYS = KINDS.product(SIDES).map { |pair| pair.join("_") }.freeze

  # 좌우는 카드 폭(420px) 안에서 내용이 남을 만큼만 허용한다
  def self.max(key)
    key.end_with?("left", "right") ? 60 : 100
  end

  # 공통값. 범위를 벗어난 값은 맞추고, 0은 저장하지 않는다
  def self.clean(values)
    clamp(values).select { |_, value| value.positive? }
  end

  # 한 영역의 값 중 공통값과 다른 것. 공통값을 없애려고 정한 0도 남긴다
  def self.overrides(values, common)
    clamp(values).reject { |key, value| value == common[key].to_i }
  end

  def self.clamp(values)
    KEYS.select { |key| values.key?(key) }.to_h { |key| [key, values[key].to_i.clamp(0, max(key))] }
  end
  private_class_method :clamp
end
