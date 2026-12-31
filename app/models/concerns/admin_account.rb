# 관리자 등록, 수정 화면에서 역할과 로그인 계정(users)을 관리자와 함께 저장한다
module AdminAccount
  extend ActiveSupport::Concern

  included do
    has_one :user_admin, dependent: :destroy
    has_one :user, through: :user_admin

    attr_writer :email, :role_id
    attr_accessor :password, :editor

    # 퇴사, 휴직으로 바뀌면 이미 되어 있는 로그인도 끊는다
    after_update -> { user&.sessions&.destroy_all }, if: -> { saved_change_to_status? && !working? }

    with_options on: :account do
      validate :role_allowed
      validate :own_status_kept
      validate :account_valid
    end
  end

  def email
    @email.nil? ? user&.email : @email
  end

  def role_id
    (@role_id.nil? ? role_admin&.role_id : @role_id).presence&.to_i
  end

  # editor: 저장하는 관리자. 첫 관리자를 만들 때(admin:create)는 없다
  def save_with_account(attributes, editor: nil)
    self.editor = editor
    assign_attributes(attributes)
    transaction { (save(context: :account) && save_role && save_account) || raise(ActiveRecord::Rollback) } || false
  end

  # 로그인 계정은 지워서 같은 이메일을 다시 쓸 수 있게 하고, 관리자와 로그인 기록은 목록에서만 숨긴다
  def soft_delete
    transaction do
      account = user
      update_attribute(:enable, false)
      if account
        account.sessions.destroy_all
        user_admin.destroy!
        account.delete
      end
    end
  end

  private

  def role_changed?
    role_id != role_admin&.role_id
  end

  # 자기 역할이나 상태를 바꿔서 스스로 막히는 일을 막는다. 그래서 최고관리자는 늘 한 명 이상 남는다
  def role_allowed
    return errors.add(:role_id, :blank) if role_id.nil?
    return unless role_changed?
    return errors.add(:role_id, :own) if self == editor

    errors.add(:role_id, :inclusion) unless Role.exists?(id: role_id, enable: true)
  end

  def own_status_kept
    errors.add(:status, :own) if self == editor && status_changed?
  end

  def account
    @account ||= user || User.new
    @account.assign_attributes({ name: name, email: email.to_s, password: password.presence }.compact)
    @account
  end

  def account_valid
    errors.add(:password, :blank) if account.password_digest.blank?
    return if account.valid?

    account.errors.each do |error|
      name = error.attribute.in?(%i[email password]) ? error.attribute : :base
      errors.add(name, error.type, **error.options.except(:value))
    end
  end

  def save_role
    (role_admin || build_role_admin).update!(role_id: role_id) if role_changed?
    true
  end

  def save_account
    created = account.new_record?
    account.save!
    create_user_admin!(user: account) if created
    # 비밀번호가 바뀌면 다른 곳의 로그인을 끊는다
    account.sessions.where.not(id: Current.session&.id).destroy_all if password.present?
    true
  end
end
