# 목록에서 한 번에 볼 개수를 고르고, 고른 개수를 목록마다 쿠키에 기억한다
module Admin::PerPage
  extend ActiveSupport::Concern

  PER_PAGES = [10, 20, 50, 100].freeze
  DEFAULT_PER_PAGE = 20

  private

  def paged(records)
    key = "#{controller_name}_per_page"
    picked = [params[:per_page], cookies[key]].map(&:to_i).find { |count| count.in?(PER_PAGES) }
    cookies.permanent[key] = { value: picked, same_site: :lax } if picked && picked == params[:per_page].to_i
    @per_page = picked || DEFAULT_PER_PAGE
    records.page(params[:page]).per(@per_page)
  end
end
