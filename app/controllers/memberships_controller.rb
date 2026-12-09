class MembershipsController < ApplicationController
  before_action -> { require_sign_in("Please sign in to manage your membership.") }
  before_action :require_vip_eligible

  # GET /membership
  def show
    flash.now[:notice] = "Payment canceled. You weren't charged." if params[:checkout] == "canceled"
  end

  # POST /membership/upgrade (pay with credits)
  def upgrade
    if current_user.upgrade_to_vip(ip_address: request.remote_ip)
      redirect_to membership_path, notice: "Welcome to NYU Violet VIP"
    else
      redirect_to membership_path, alert: "You need #{User::VIP_UPGRADE_COST} credits to upgrade to VIP"
    end
  end

  # POST /membership/checkout (pay by card on Stripe Checkout)
  def checkout
    return redirect_to(membership_path) if current_user.vip?

    card = VipCardCheckout.new
    return redirect_to(membership_path, alert: "Card payments aren't set up yet.") unless card.available?

    # Stripe fills in {CHECKOUT_SESSION_ID} itself, so it is added outside the URL helper.
    url = card.start(user: current_user,
                     success_url: "#{checkout_success_membership_url}?session_id={CHECKOUT_SESSION_ID}",
                     cancel_url: membership_url(checkout: "canceled"))
    redirect_to url, allow_other_host: true, status: :see_other
  rescue Stripe::StripeError
    redirect_to membership_path, alert: "We couldn't reach Stripe. Please try again."
  end

  # GET /membership/checkout/success (Stripe sends the student back here after paying)
  def checkout_success
    if VipCardCheckout.new.finish(session_id: params[:session_id], user: current_user, ip_address: request.remote_ip)
      redirect_to membership_path, notice: "Welcome to NYU Violet VIP"
    else
      redirect_to membership_path, alert: "We couldn't confirm your card payment."
    end
  rescue Stripe::StripeError
    redirect_to membership_path, alert: "We couldn't reach Stripe. Please try again."
  end

  private

  # Merchants, moderators and admins run the app; VIP is a student plan.
  def require_vip_eligible
    redirect_to profile_path, alert: User::VIP_STUDENTS_ONLY_MESSAGE unless current_user.vip_eligible?
  end
end
