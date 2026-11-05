module Admin
  class AuditLogsController < ApplicationController
    PER_PAGE = 50

    before_action -> { require_sign_in("Please sign in to view that page.") }
    before_action :require_admin

    # GET /admin/audit_logs
    def index
      @events = AuditLog.distinct.order(:event).pluck(:event)
      @filter = AuditLogFilter.new(params.permit(:event, :email, :from, :to))
      @page = [ params[:page].to_i, 1 ].max

      if @filter.valid?
        load_page(@filter.apply(AuditLog.includes(:user).newest_first))
      else
        @entries = []
        render :index, status: :unprocessable_content
      end
    end

    # GET /admin/audit_logs/:id
    def show
      @entry = AuditLog.find(params[:id])
    end

    private

    # Loads one page of entries, fetching one extra row to know whether a next page exists.
    def load_page(scope)
      rows = scope.offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
      @next_page = rows.size > PER_PAGE
      @entries = rows.first(PER_PAGE)
    end

    def require_admin
      return if current_user.admin?

      AuditLog.create!(user: current_user, event: "authorization.denied",
                       record_type: "AuditLog", ip_address: request.remote_ip)
      redirect_to root_path, alert: "You are not authorized to access this page"
    end
  end
end
