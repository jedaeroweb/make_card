class Admin::AdminsController < Admin::AdminController
  include Admin::PerPage

  authorize_resource
  before_action :set_admin, only: [:edit, :update, :destroy]

  def index
    admins = Admin.where(enable: true)
    @admin_count = admins.count
    @admins = paged(admins.preload(:role, :user).order(:id))
  end

  def new
    @admin = Admin.new(registration_date: Date.current)
  end

  def edit
  end

  def create
    @admin = Admin.new

    if @admin.save_with_account(admin_params, editor: current_admin)
      redirect_to admin_admins_path, status: :see_other, notice: t("flash.saved")
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @admin.save_with_account(admin_params, editor: current_admin)
      redirect_to admin_admins_path, status: :see_other, notice: t("flash.saved")
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    return redirect_to admin_admins_path, status: :see_other, alert: t("admin.admins.own_delete") if @admin == current_admin

    @admin.soft_delete
    redirect_to admin_admins_path, status: :see_other, notice: t("admin.admins.deleted", name: @admin.name)
  end

  private

  def set_admin
    @admin = Admin.where(enable: true).find(params[:id])
  end

  def admin_params
    params.expect(admin: [:name, :phone, :registration_date, :status, :role_id, :email, :password])
  end
end
