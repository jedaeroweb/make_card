class Admin < ApplicationRecord
  include AdminAccount

  WORKING = "H".freeze
  # H 재직, R 퇴사, L 휴직
  STATUSES = [WORKING, "R", "L"].freeze

  has_one :role_admin, dependent: :destroy
  has_one :role, through: :role_admin
  has_many :admin_login_logs, dependent: :delete_all

  before_validation { self.registration_date ||= Date.current }
  validates :name, presence: true, length: { maximum: 60 }
  validates :phone, length: { maximum: 20 }
  validates :status, inclusion: { in: STATUSES }

  # 로그인할 수 없는 이유. 로그인할 수 있으면 nil
  def login_block
    return "deleted" unless enable?

    status unless status == WORKING
  end

  def working?
    login_block.nil?
  end

  def role?(name)
    role&.role == name.to_s
  end
end
