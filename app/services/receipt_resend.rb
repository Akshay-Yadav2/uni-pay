# Emails a payment's receipt again if the rules allow it. Shared by the web
# receipts page and the API so both apply the daily cap and refuse unconfirmed
# addresses the same way.
class ReceiptResend
  # outcome: :queued, :limit_reached or :email_unconfirmed
  Result = Struct.new(:outcome, :receipt)

  MESSAGES = {
    limit_reached: "You have re-sent this receipt too many times today.",
    email_unconfirmed: "Confirm your email address before asking for receipts."
  }.freeze

  def initialize(payment)
    @payment = payment
  end

  def call
    return Result.new(:limit_reached, nil) unless Receipt.resend_allowed_for?(@payment)

    receipt = ReceiptIssuer.new(@payment, resend: true).call
    receipt ? Result.new(:queued, receipt) : Result.new(:email_unconfirmed, nil)
  end
end
