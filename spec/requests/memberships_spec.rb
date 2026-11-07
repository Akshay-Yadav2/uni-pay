require "rails_helper"

RSpec.describe "Membership", type: :request do
  let(:student) { User.create!(name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123") }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to the sign in page" do
      get membership_path

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("Please sign in to manage your membership.")
    end
  end

  describe "the membership page" do
    it "shows a Free student their plan, the VIP benefits, the price and an upgrade button" do
      sign_in(student)

      get membership_path

      expect(response.body).to include("Your plan: Free", "500 credits a day", "No platform fee", "200 credits")
      expect(response.body).to include('value="Upgrade to VIP"')
    end

    it "shows a VIP their plan and no upgrade button" do
      student.update!(tier: "vip")
      sign_in(student)

      get membership_path

      expect(response.body).to include("Your plan: NYU Violet VIP")
      expect(response.body).not_to include('value="Upgrade to VIP"')
    end
  end

  describe "upgrading" do
    it "upgrades a Free student with enough credits and welcomes them" do
      Wallet.create!(user: student, balance: 300)
      sign_in(student)

      post upgrade_membership_path
      follow_redirect!

      expect(response.body).to include("Welcome to NYU Violet VIP")
      expect(student.reload).to be_vip
    end

    it "tells a student without enough credits how many they need" do
      Wallet.create!(user: student, balance: 150)
      sign_in(student)

      post upgrade_membership_path
      follow_redirect!

      expect(response.body).to include("You need 200 credits to upgrade to VIP")
      expect(student.reload).not_to be_vip
    end

    it "does not let a visitor who is not signed in upgrade" do
      post upgrade_membership_path

      expect(response).to redirect_to(login_path)
    end
  end
end
