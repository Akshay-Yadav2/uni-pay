class PaydropRequestsController < ApplicationController
  CONFIRM_MESSAGES = {
    incorrect: "Incorrect PayDrop code",
    expired: "This PayDrop request has expired",
    cancelled: "PayDrop request cancelled after too many attempts",
    insufficient_balance: "Insufficient balance",
    sms_failed: "We could not send your verification code. Please try again.",
    verifying: "This PayDrop is waiting for the SMS code sent to your phone"
  }.freeze

  before_action { require_sign_in("Please sign in to use PayDrop.") }
  before_action :require_vip, only: :create
  before_action :load_own_request, only: [ :show, :confirm ]

  def create
    @paydrop_request = current_user.sent_paydrop_requests.new(create_params)

    if !PaydropPresence.nearby?(current_user, @paydrop_request.recipient)
      @paydrop_request.errors.add(:base, "#{@paydrop_request.recipient&.display_name || 'That student'} is no longer nearby")
      render_form
    elsif @paydrop_request.save
      redirect_to @paydrop_request
    else
      render_form
    end
  end

  def show
  end

  def confirm
    result = @paydrop_request.confirm!(params[:code])

    if result == :completed
      redirect_to @paydrop_request
    elsif result == :sms_required
      redirect_to verify_transfer_path(@paydrop_request.transfer),
                  notice: "Code sent to #{@paydrop_request.transfer.sms_verification.masked_destination}"
    else
      flash.now[:alert] = CONFIRM_MESSAGES.fetch(result)
      render :show, status: :unprocessable_entity
    end
  end

  private

  def create_params
    permitted = params.fetch(:paydrop_request, {}).permit(:recipient_id, :amount)
    { recipient: User.find_by(id: permitted[:recipient_id]), amount: permitted[:amount] }
  end

  def require_vip
    redirect_to paydrop_path, alert: PaydropRequest::VIP_ONLY_MESSAGE unless current_user.vip?
  end

  # Only the sender can see or confirm their own PayDrop.
  def load_own_request
    @paydrop_request = current_user.sent_paydrop_requests.find_by(id: params[:id])
    head :not_found unless @paydrop_request
  end

  def render_form
    @incoming = PaydropRequest.incoming_for(current_user)
    @nearby = PaydropPresence.nearby_for(current_user)
    render "paydrop/show", status: :unprocessable_entity
  end
end
