# 로그인한 관리자가 자기 정보와 비밀번호를 바꾼다
class Admin::ProfilesController < Admin::AdminController
  before_action -> { @admin = Admin.find(current_admin.id) }

  def edit
  end

  def update
    attributes = params.expect(admin: [:name, :phone, :email, :password, :current_password])
    current_password = attributes.delete(:current_password)

    if !@admin.user.authenticate(current_password.to_s)
      @admin.assign_attributes(attributes)
      @admin.errors.add(:base, t("admin.profile.wrong_password"))
      render :edit, status: :unprocessable_content
    elsif @admin.save_with_account(attributes, editor: current_admin)
      redirect_to edit_admin_profile_path, status: :see_other, notice: t("flash.saved")
    else
      render :edit, status: :unprocessable_content
    end
  end
end
