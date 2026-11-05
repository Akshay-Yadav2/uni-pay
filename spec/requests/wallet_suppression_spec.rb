require "rails_helper"

RSpec.describe "Wallet notice for a bounced address", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "rs10248@nyu.edu", password: "password123", tenant: tenant) }
  let!(:wallet) { Wallet.create!(user: student, balance: 100) }

  before { post login_path, params: { email: student.email, password: "password123" } }

  it "asks the student to update an address that has bounced" do
    SuppressedEmail.create!(address: student.email, reason: "bounce", suppressed_at: Time.current)

    get wallet_path

    expect(response.body).to include("Please update your email address")
  end

  it "says nothing when the address is fine" do
    get wallet_path

    expect(response.body).not_to include("Please update your email address")
  end
end
