require "rails_helper"

# Admins can change the daily sending limits. The plan pages and the membership API must show
# the limits that are actually enforced, not the original 50/500.
RSpec.describe "Daily limits shown on the plan pages", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tenant) }

  before do
    SystemParameter.create!(key: "free_daily_transfer_limit", value: 75)
    SystemParameter.create!(key: "vip_daily_transfer_limit", value: 750)
  end

  def sign_in
    post login_path, params: { email: student.email, password: "password123" }
  end

  def text
    response.parsed_body.text.squish
  end

  it "shows the admin's limits in the compare plans table, the VIP card and the current plan" do
    sign_in

    get membership_path

    limit_row = response.parsed_body.css(".compare-plans tbody tr").first.css("td").map { |cell| cell.text.squish }
    expect(limit_row).to eq([ "Daily sending limit", "75 cr", "750 cr" ])
    expect(response.parsed_body.css(".plan-current .chip").text.squish).to start_with("75 a day")
    expect(text).to include("Send up to 750 credits a day")
    expect(text).not_to include("500 credits a day")
  end

  it "shows the admin's VIP limit on the dashboard banner" do
    sign_in

    get dashboard_path

    expect(text).to include("Send 750 a day with no fees")
  end

  it "returns the admin's limits from the membership API" do
    Wallet.create!(user: student, balance: 250)

    get "/api/v1/membership", headers: { "Authorization" => "Bearer #{ApiAccessToken.issue(user: student)}" }

    membership = response.parsed_body.fetch("membership")
    expect(membership.fetch("daily_transfer_limit")).to eq(75)
    expect(membership.dig("vip_offer", "daily_transfer_limit")).to eq(750)
  end
end
