module Admin
  class TransfersController < ApplicationController
    include AdminOnly

    # GET /admin/transfers/:id
    def show
      @transfer = Transfer.includes(:sender, :recipient, :disputes).find(params[:id])
    end
  end
end
