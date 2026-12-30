module ApplicationHelper
  LOCALE_LABELS = {
    "ko" => "한국어",
    "en" => "English",
    "ja" => "日本語",
    "zh-CN" => "中文",
    "fr" => "Français",
    "es" => "Español",
    "de" => "Deutsch"
  }.freeze

  LOCALE_FLAGS = {
    "ko" => "kr",
    "en" => "gb",
    "ja" => "jp",
    "zh-CN" => "cn",
    "fr" => "fr",
    "es" => "es",
    "de" => "de"
  }.freeze

  def locale_label(locale)
    LOCALE_LABELS.fetch(locale.to_s, locale.to_s)
  end

  def locale_flag(locale)
    LOCALE_FLAGS.fetch(locale.to_s, "un")
  end

  def image_size_limit_text
    t("common.image_size_limit", max: number_to_human_size(ImageSizeLimit::MAX))
  end

  def gallery_over_limit_text(over)
    t("gallery_pictures.over_limit", max: Gallery::MAX_PICTURES, over: over)
  end
end
