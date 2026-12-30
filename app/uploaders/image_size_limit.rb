# 카드에 올리는 이미지 한 장의 크기 제한. 화면의 안내와 업로드 전 검사도 이 값을 쓴다
module ImageSizeLimit
  MAX = 10.megabytes

  def size_range
    1.byte..MAX
  end
end
