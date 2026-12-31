class Admin::AdminLoginLogsController < Admin::AdminController
  include Admin::PerPage

  authorize_resource

  def index
    @log_count = AdminLoginLog.count
    @logs = paged(AdminLoginLog.preload(:admin).order(id: :desc))
  end
end
