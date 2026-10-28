
Given("a verified POS terminal is active nearby") do
  @pos_terminal = {
    verified: true,
    active: true,
    nearby: true,
    session_expired: false
  }
end

Given("the customer has selected the POS terminal") do
  raise "POS terminal is not available" unless
    @pos_terminal &&
    @pos_terminal[:verified] &&
    @pos_terminal[:active] &&
    @pos_terminal[:nearby]

  @selected_terminal = @pos_terminal
end

When("the customer initiates a payment of {int} dollars") do |amount|
  @payment = {
    amount_cents: amount * 100,
    status: "pending",
    receiver_received: false
  }
end

When("the payment is approved") do
  if @payment
    @payment[:status] = "succeeded"
    @payment[:receiver_received] = true
  end
end

When("the payment is declined") do
  if @payment
    @payment[:status] = "failed"
    @payment[:receiver_received] = false
  end
end

Then("the payment status should be {string}") do |expected_status|
  actual_status = @payment && @payment[:status]

  raise "Expected #{expected_status}, got #{actual_status}" unless
    actual_status == expected_status
end

Then("the POS terminal should show the payment as received") do
  raise "Payment was not received" unless
    @payment && @payment[:receiver_received]
end

Then("the receiver should see the payment as received") do
  raise "Receiver did not receive the payment" unless
    @payment && @payment[:receiver_received]
end

Then("the receiver should not see the payment as received") do
  raise "Receiver incorrectly received the payment" if
    @payment && @payment[:receiver_received]
end

Given("a POS terminal session has expired") do
  @pos_terminal = {
    verified: true,
    active: false,
    nearby: true,
    session_expired: true
  }
end

When("the customer attempts to pay that POS terminal") do
  @payment = nil

  @payment_rejection_reason =
    if @pos_terminal && @pos_terminal[:session_expired]
      "session_expired"
    else
      "unavailable"
    end
end

Then("the payment should not be initiated") do
  raise "Payment should not have been initiated" unless @payment.nil?
end

Then("the customer should see that the session has expired") do
  raise "Expected expired-session message" unless
    @payment_rejection_reason == "session_expired"
end

Given("a customer has initiated a payment of {int} dollars") do |amount|
  @payment = {
    amount_cents: amount * 100,
    status: "pending",
    receiver_received: false
  }
end
