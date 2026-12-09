require "rails_helper"
require "support/fake_stripe_gateway"

# VIP is a student plan. Merchants, moderators and admins never see the VIP offers and
# cannot buy VIP, on the web or through the API. Students and event organizers still can.
RSpec.describe "VIP is only offered to students", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }

  def make_user(role, email)
    User.create!(name: "#{role.capitalize} User", email: email, password: "password123", role: role, tenant: tenant)
        .tap { |user| user.create_wallet!(balance: 300) }
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def api_headers(user)
    { "Authorization" => "Bearer #{ApiAccessToken.issue(user: user)}" }
  end

  %w[merchant moderator admin].each do |role|
    context "for a #{role}" do
      let(:staff) { make_user(role, "#{role}1@nyu.edu") }

      before { sign_in(staff) }

      it "hides the VIP offers on the dashboard, wallet, profile and PayDrop pages" do
        get dashboard_path
        expect(response.body).not_to include("vip-banner")

        get wallet_path
        expect(response.body).not_to include("Go VIP")

        get profile_path
        expect(response.body).not_to include("Upgrade to VIP", %(href="#{membership_path}"))

        get paydrop_path
        expect(response.body).not_to include("Upgrade to VIP")
        expect(response.body).to include("PayDrop is for student accounts.")
      end

      it "turns them away from the membership page" do
        get membership_path

        expect(response).to redirect_to(profile_path)
        expect(flash[:alert]).to eq("VIP is only for student accounts.")
      end

      it "does not sell them VIP for credits or start a card checkout" do
        post upgrade_membership_path
        expect(flash[:alert]).to eq("VIP is only for student accounts.")

        post checkout_membership_path
        expect(response).to redirect_to(profile_path)

        expect(staff.reload).not_to be_vip
        expect(staff.wallet.reload.balance).to eq(300)
      end

      it "refuses the API upgrade with 403 and shows no VIP offer" do
        patch "/api/v1/users/#{staff.id}", params: { user: { tier: "vip" } }, headers: api_headers(staff)

        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body.dig("error", "message")).to eq("VIP is only for student accounts.")
        expect(staff.reload).not_to be_vip

        get "/api/v1/membership", headers: api_headers(staff)
        expect(response.parsed_body.dig("membership", "vip_offer")).to be_nil
      end
    end
  end

  %w[student organizer].each do |role|
    it "still offers VIP to a #{role}" do
      user = make_user(role, "#{role}1@nyu.edu")
      sign_in(user)

      get membership_path
      expect(response.body).to include("Pay 200 credits")

      post upgrade_membership_path
      expect(user.reload).to be_vip
    end
  end
end
