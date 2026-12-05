# Scenarios that pay by card swap in FakeStripeGateway ("Given card payments are set up").
# Put the real lookup back afterwards so no other scenario sees the fake.
require Rails.root.join("spec/support/fake_stripe_gateway")

After do
  VipCardCheckout.gateway = nil
end
