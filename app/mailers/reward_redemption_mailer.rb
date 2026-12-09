class RewardRedemptionMailer < ApplicationMailer
  def confirmation(redemption)
    @redemption = redemption
    @user = redemption.user
    @item = redemption.marketplace_item
    @pass_url = reward_pass_url(token: redemption.pass_token)
    @qr_url = reward_pass_qr_url(token: redemption.pass_token)

    mail(to: @user.email, subject: "You redeemed #{@item.name} on Uni Pay")
  end
end
