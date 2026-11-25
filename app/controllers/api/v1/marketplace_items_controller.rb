module Api
  module V1
    class MarketplaceItemsController < BaseController
      before_action :require_admin, only: [ :create ]

      def index
        items = MarketplaceItem
          .where(tenant: current_user.tenant, listed: true)
          .order(:name)

        if params[:tier].present? && User::TIERS.include?(params[:tier])
          items = items.where(required_tier: [ nil, params[:tier] ])
        end

        render json: {
          items: items.map { |item| marketplace_item_payload(item) }
        }, status: :ok
      end

      def create
        item = MarketplaceItem.new(marketplace_item_params)
        item.tenant = current_user.tenant
        item.required_tier = nil if item.required_tier.blank?
        item.save!

        render json: {
          item: marketplace_item_payload(item)
        }, status: :created
      end

      private

      def require_admin
        return if current_user.admin?

        AuditLog.create!(
          user: current_user,
          event: "authorization.denied",
          record_type: controller_name.classify,
          ip_address: request.remote_ip
        )

        render_api_error(
          AdminOnly::NOT_AUTHORIZED,
          status: :forbidden,
          code: "forbidden"
        )
      end

      def marketplace_item_params
        params.require(:marketplace_item).permit(
          :name,
          :credit_cost,
          :required_tier
        )
      end

      def marketplace_item_payload(item)
        {
          id: item.id,
          name: item.name,
          credit_cost: item.credit_cost,
          required_tier: item.required_tier,
          available: item.available_to?(current_user)
        }
      end
    end
  end
end
