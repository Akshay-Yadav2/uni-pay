class DisputesController < ApplicationController
  before_action { require_sign_in("Please sign in to dispute a transfer.") }
  before_action :load_own_transfer

  def new
    @dispute = @transfer.disputes.new
  end

  def create
    @dispute = @transfer.disputes.new(opened_by: current_user, reason: params.dig(:dispute, :reason))

    if @dispute.save
      redirect_to wallet_path, notice: "Dispute opened for transfer #{@transfer.reference}"
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # Students can only dispute transfers they sent or received.
  def load_own_transfer
    @transfer = Transfer.where(sender: current_user).or(Transfer.where(recipient: current_user))
                        .find_by(id: params[:transfer_id])
    redirect_to wallet_path, alert: "You can only dispute your own transfers" unless @transfer
  end
end
