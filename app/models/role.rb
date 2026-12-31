# 관리자의 역할. 할 수 있는 일은 AdminAbility 에 있다
class Role < ApplicationRecord
  # 높은 등급부터
  RANKS = %w[super_administrator administrator reader].freeze

  has_many :role_admins, dependent: :restrict_with_error

  validates :role, inclusion: { in: RANKS }

  def self.ranked
    where(enable: true).sort_by { |role| RANKS.index(role.role) }
  end

  # 화면 언어에 맞춘 이름. 번역은 site.admin.*.yml 의 admin.roles 에 있고, 없으면 저장된 이름을 쓴다
  def title
    I18n.t("admin.roles.#{role}", default: super.to_s)
  end
end
