module Api
  module V1
    # Read-only audit log search for admins, same filters as the admin page.
    class AuditLogsController < BaseController
      PER_PAGE = Admin::AuditLogsController::PER_PAGE

      before_action { require_api_role(current_user.admin?) }

      def index
        filter = AuditLogFilter.new(params.permit(:event, :email, :from, :to))
        unless filter.valid?
          return render_api_error(filter.errors.full_messages.first, status: :unprocessable_content, code: "invalid_filter")
        end

        page = [ params[:page].to_i, 1 ].max
        rows = filter.apply(AuditLog.includes(:user).newest_first).offset((page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a

        render json: { entries: rows.first(PER_PAGE).map { |entry| entry_payload(entry) },
                       page: page, next_page: (page + 1 if rows.size > PER_PAGE) }
      end

      def show
        render json: { entry: entry_payload(AuditLog.find(params[:id])) }
      end

      private

      def entry_payload(entry)
        {
          id: entry.id,
          event: entry.event,
          user: entry.user&.email,
          ip_address: entry.ip_address,
          record_type: entry.record_type,
          record_id: entry.record_id,
          changes: entry.audited_changes,
          created_at: entry.created_at.iso8601
        }
      end
    end
  end
end
