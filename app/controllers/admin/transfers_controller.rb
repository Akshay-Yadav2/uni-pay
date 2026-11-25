module Admin
  class TransfersController < ApplicationController
    include AdminOnly

    # GET /admin/transfers/:id
    def show
      @transfer = Transfer.includes(:sender, :recipient, :disputes).find(params[:id])
    end

    private

    def allowed_on_admin_page?
      current_user.dispute_staff?
    end
  end
end
