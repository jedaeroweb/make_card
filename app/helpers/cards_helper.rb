module CardsHelper
  # {field}_color, _size, _align 값으로 style 속성을 만든다. 지정하지 않은 값은 넣지 않는다
  def text_style(record, field)
    color, size, align = %w[color size align].map { |name| record.public_send("#{field}_#{name}").presence }

    [
      ("color: #{color};" if color),
      ("font-size: #{size}px;" if size),
      ("text-align: #{align};" if align)
    ].compact.join(" ").presence
  end
end
