
require "rails_helper"

RSpec.describe "Marketplace catalog", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:other_tenant) { Tenant.create!(name: "NYU Stern") }

  let(:user) do
    User.create!(
      email: "student@nyu.edu",
      password: "password123",
      tier: "free",
      tenant: tenant
    )
  end

  def sign_in(user)
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end

  def create_item(tenant:, name:, cost:, tier: nil, listed: true)
    MarketplaceItem.create!(
      tenant: tenant,
      name: name,
      credit_cost: cost,
      required_tier: tier,
      listed: listed
    )
  end

  describe "GET /marketplace_items" do
    context "when not signed in" do
      it "redirects to the login page" do
        get marketplace_items_path

        expect(response).to redirect_to(login_path)
        expect(flash[:alert]).to eq(
          "Please sign in to browse the marketplace."
        )
      end
    end

    context "when signed in" do
      before { sign_in(user) }

      it "displays listed marketplace items and their credit costs" do
        create_item(
          tenant: tenant,
          name: "NYU Hoodie",
          cost: 100,
          tier: "free"
        )

        get marketplace_items_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("NYU Hoodie")
        expect(response.body).to include("100 credits")
      end

      it "does not display unlisted items" do
        create_item(
          tenant: tenant,
          name: "Hidden Hoodie",
          cost: 100,
          listed: false
        )

        get marketplace_items_path

        expect(response.body).not_to include("Hidden Hoodie")
      end

      it "does not display items belonging to another tenant" do
        create_item(
          tenant: other_tenant,
          name: "Stern Hoodie",
          cost: 150
        )

        get marketplace_items_path

        expect(response.body).not_to include("Stern Hoodie")
      end

      it "displays an empty catalog message when no items are listed" do
        get marketplace_items_path

        expect(response.body).to include(
          "No marketplace items are currently available."
        )
      end

      it "displays items without a tier requirement" do
        create_item(
          tenant: tenant,
          name: "Campus Notebook",
          cost: 25,
          tier: nil
        )

        get marketplace_items_path

        expect(response.body).to include("Campus Notebook")
        expect(response.body).to include("No membership tier required.")
      end

      it "filters the catalog by the selected tier" do
        create_item(
          tenant: tenant,
          name: "Free Notebook",
          cost: 25,
          tier: "free"
        )

        create_item(
          tenant: tenant,
          name: "VIP Hoodie",
          cost: 200,
          tier: "vip"
        )

        get marketplace_items_path, params: { tier: "free" }

        expect(response.body).to include("Free Notebook")
        expect(response.body).not_to include("VIP Hoodie")
      end

      it "displays a message when no items match the selected tier" do
        get marketplace_items_path, params: { tier: "vip" }

        expect(response.body).to include(
          "No matching items found for the selected tier."
        )
      end

      it "shows VIP items as restricted to free members" do
        create_item(
          tenant: tenant,
          name: "VIP Hoodie",
          cost: 200,
          tier: "vip"
        )

        get marketplace_items_path

        expect(response.body).to include("VIP Hoodie")
        expect(response.body).to include("Restricted.")
        expect(response.body).to include("Upgrade to Vip")
      end

      it "shows VIP items as eligible to VIP members" do
        vip_user = User.create!(
          email: "vip@nyu.edu",
          password: "password123",
          tier: "vip",
          tenant: tenant
        )

        delete logout_path
        sign_in(vip_user)

        create_item(
          tenant: tenant,
          name: "VIP Hoodie",
          cost: 200,
          tier: "vip"
        )

        get marketplace_items_path

        expect(response.body).to include("VIP Hoodie")
        expect(response.body).to include(
          "Eligible for your membership tier."
        )
      end
    end
  end
end
