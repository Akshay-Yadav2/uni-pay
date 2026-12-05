require "rails_helper"

RSpec.describe "Dashboard links", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }

  def sign_in_as(attrs = {})
    user = User.create!({ name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tandon }.merge(attrs))
    post login_path, params: { email: user.email, password: "password123" }
    get dashboard_path
    user
  end

  def link?(text, href)
    response.body.include?(%(href="#{href}">#{text}</a>))
  end

  it "links a student to every page they can use" do
    sign_in_as

    expect(response.body).to include(%(href="#{wallet_path}"))
    expect(link?("Send credits", new_transfer_path)).to be(true)
    expect(link?("Add money", new_wallet_top_up_path)).to be(true)
    expect(link?("Transaction history", wallet_transactions_path)).to be(true)
    expect(link?("Marketplace", marketplace_items_path)).to be(true)
    expect(link?("Receipts", receipts_path)).to be(true)
    expect(response.body).to include(%(href="#{membership_path}"), %(href="#{profile_path}"))
  end

  it "leaves the Wallet shortcut to the tab bar" do
    sign_in_as

    expect(link?("Wallet", wallet_path)).to be(false)
  end

  it "only shows PayDrop to VIP students" do
    sign_in_as
    expect(link?("PayDrop", paydrop_path)).to be(false)

    delete logout_path
    sign_in_as(email: "jk7425@nyu.edu", tier: "vip")
    expect(link?("PayDrop", paydrop_path)).to be(true)
  end

  it "shows organizers a link to create an event" do
    sign_in_as(role: "organizer")

    expect(link?("Create an event", new_event_path)).to be(true)
  end

  it "hides the campus pages while the campus request is waiting for approval" do
    sign_in_as(tenant: nil, requested_tenant: tandon)

    expect(response.body).to include("pending approval")
    expect(response.body).not_to include(%(href="#{wallet_path}"))
    expect(link?("Send credits", new_transfer_path)).to be(false)
    expect(link?("Add money", new_wallet_top_up_path)).to be(false)
  end
end
