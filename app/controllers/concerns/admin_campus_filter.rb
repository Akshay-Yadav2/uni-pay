# Admin pages and API endpoints that can be narrowed to one campus or opened to all of them.
module AdminCampusFilter
  extend ActiveSupport::Concern

  private

  def campus_filter
    @campus_filter ||= CampusFilter.new(params[:campus], default: current_user.tenant)
  end

  # Users waiting for an admin to approve the campus they asked for, on every campus.
  def pending_campus_requests
    User.active.where(tenant_id: nil).where.not(requested_tenant_id: nil)
  end
end
