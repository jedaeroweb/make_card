class AdminAbility
  include CanCan::Ability

  def initialize(admin)
    return if admin&.role.nil?

    can :read, Card
    return if admin.role?(:reader)

    can :manage, Card
    can :manage, [Admin, AdminLoginLog] if admin.role?(:super_administrator)
  end
end
