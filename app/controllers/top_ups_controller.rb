class TopUpsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to add money.") }
  before_action :require_credit_holder

  # GET /wallet/add-money/new
  def new
    @wallet = current_wallet
    flash.now[:notice] = "Payment canceled. You weren't charged." if params[:checkout] == "canceled"
  end

  # POST /wallet/add-money (go to Stripe Checkout)
  def create
    dollars = CardTopUp.dollars_from(params[:custom_dollars].presence || params[:dollars])
    return redirect_to(new_wallet_top_up_path, alert: "Enter a whole-dollar amount from $1 to $50.") unless dollars

    top_up = CardTopUp.new
    return redirect_to(new_wallet_top_up_path, alert: "Card payments aren't set up yet.") unless top_up.available?

    # Stripe fills in {CHECKOUT_SESSION_ID} itself, so it is added outside the URL helper.
    url = top_up.start(user: current_user, dollars: dollars,
                       success_url: "#{success_wallet_top_up_url}?session_id={CHECKOUT_SESSION_ID}",
                       cancel_url: new_wallet_top_up_url(checkout: "canceled"))
    redirect_to url, allow_other_host: true, status: :see_other
  rescue Stripe::StripeError
    redirect_to new_wallet_top_up_path, alert: "We couldn't reach Stripe. Please try again."
  end

  # GET /wallet/add-money/success (Stripe sends the student back here after paying)
  def success
    credits = CardTopUp.new.finish(session_id: params[:session_id], user: current_user)
    if credits
      redirect_to wallet_path, notice: "Added #{credits} credits to your wallet."
    else
      redirect_to wallet_path, alert: "We couldn't confirm your card payment."
    end
  rescue Stripe::StripeError
    redirect_to wallet_path, alert: "We couldn't reach Stripe. Please try again."
  end
end
