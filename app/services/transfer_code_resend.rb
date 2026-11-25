# Sends a fresh SMS code for a transfer waiting on verification, if the resend
# rules allow it. Shared by the web page and the API so both enforce the same
# once-a-minute and three-resend limits.
class TransferCodeResend
  # outcome: :sent, :not_pending, :too_soon, :too_many or :failed
  Result = Struct.new(:outcome, :sent_to)

  def initialize(transfer)
    @transfer = transfer
  end

  def call
    refusal = SmsVerification.resend_refusal_for(@transfer)
    return Result.new(refusal, nil) if refusal
    return Result.new(:failed, nil) unless Twilio::VerificationSender.new(@transfer).call.ok?

    Result.new(:sent, @transfer.reload.sms_verification.masked_destination)
  end
end
