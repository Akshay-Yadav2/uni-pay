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
end
