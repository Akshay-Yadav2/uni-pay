require "rails_helper"

RSpec.describe "Marketplace Items API", type: :request do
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

  let(:vip_user) do
    User.create!(
      email: "vip@nyu.edu",
      password: "password123",
      tier: "vip",
      tenant: tenant
    )
  end

  def sign_in(user)
    post "/api/v1/session", params: {
      email: user.email,
      password: "password123"
    }, as: :json

    expect(response).to have_http_status(:ok)
    @api_token = response.parsed_body.fetch("token")
  end

  def auth_headers
    @api_token ? { "Authorization" => "Bearer #{@api_token}" } : {}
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

  def json_body
    JSON.parse(response.body)
  end

  describe "GET /api/v1/marketplace_items" do
    it "rejects unauthenticated requests" do
      get "/api/v1/marketplace_items", as: :json, headers: auth_headers

      expect(response).to have_http_status(:unauthorized)
      expect(json_body["error"]["code"]).to eq("unauthorized")
    end

    context "when signed in as a free member" do
      before { sign_in(user) }

      it "returns listed marketplace items and their credit costs" do
        item = create_item(
          tenant: tenant,
          name: "NYU Hoodie",
          cost: 100,
          tier: "free"
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"]).to include(
          {
            "id" => item.id,
            "name" => "NYU Hoodie",
            "credit_cost" => 100,
            "required_tier" => "free",
            "available" => true
          }
        )
      end

      it "does not return unlisted items" do
        create_item(
          tenant: tenant,
          name: "Hidden Hoodie",
          cost: 100,
          listed: false
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"]).to be_empty
      end

      it "does not return items belonging to another tenant" do
        create_item(
          tenant: other_tenant,
          name: "Stern Hoodie",
          cost: 150
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"]).to be_empty
      end

      it "returns an empty catalog when no items exist" do
        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"]).to eq([])
      end

      it "returns items without a tier requirement as available" do
        create_item(
          tenant: tenant,
          name: "Campus Notebook",
          cost: 25
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"].first["required_tier"]).to be_nil
        expect(json_body["items"].first["available"]).to eq(true)
      end

      it "filters marketplace items by the selected tier" do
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

        get "/api/v1/marketplace_items",
            params: { tier: "free" },
            as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)

        names = json_body["items"].map { |item| item["name"] }

        expect(names).to include("Free Notebook")
        expect(names).not_to include("VIP Hoodie")
      end

      it "returns an empty array when no items match the selected tier" do
        create_item(
          tenant: tenant,
          name: "Free Notebook",
          cost: 25,
          tier: "free"
        )

        get "/api/v1/marketplace_items",
            params: { tier: "vip" },
            as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"]).to be_empty
      end

      it "marks VIP items as unavailable to free members" do
        create_item(
          tenant: tenant,
          name: "VIP Hoodie",
          cost: 200,
          tier: "vip"
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"].first["name"]).to eq("VIP Hoodie")
        expect(json_body["items"].first["available"]).to eq(false)
      end
    end

    context "when signed in as a VIP member" do
      before { sign_in(vip_user) }

      it "marks VIP items as available to VIP members" do
        create_item(
          tenant: tenant,
          name: "VIP Hoodie",
          cost: 200,
          tier: "vip"
        )

        get "/api/v1/marketplace_items", as: :json, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_body["items"].first["name"]).to eq("VIP Hoodie")
        expect(json_body["items"].first["available"]).to eq(true)
      end
    end
  end
end
