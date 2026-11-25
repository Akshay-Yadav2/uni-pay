require "rails_helper"

RSpec.describe "Marketplace Item Creation API", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:other_tenant) { Tenant.create!(name: "NYU Stern") }

  let(:admin) do
    User.create!(
      email: "admin@nyu.edu",
      password: "password123",
      role: "admin",
      tier: "free",
      tenant: tenant
    )
  end

  let(:student) do
    User.create!(
      email: "student@nyu.edu",
      password: "password123",
      role: "student",
      tier: "free",
      tenant: tenant
    )
  end

  let(:valid_params) do
    {
      marketplace_item: {
        name: "NYU Hoodie",
        credit_cost: 100,
        required_tier: "free"
      }
    }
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

  def json_body
    JSON.parse(response.body)
  end

  describe "POST /api/v1/marketplace_items" do
    context "when not signed in" do
      it "rejects unauthenticated requests" do
        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unauthorized)
        expect(json_body["error"]["code"]).to eq("unauthorized")
      end
    end

    context "when signed in as an admin" do
      before { sign_in(admin) }

      it "creates a marketplace item successfully" do
        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.to change(MarketplaceItem, :count).by(1)

        expect(response).to have_http_status(:created)

        item = MarketplaceItem.last

        expect(item.name).to eq("NYU Hoodie")
        expect(item.credit_cost).to eq(100)
        expect(item.required_tier).to eq("free")
        expect(item.tenant).to eq(tenant)

        expect(json_body["item"]["id"]).to eq(item.id)
        expect(json_body["item"]["name"]).to eq("NYU Hoodie")
        expect(json_body["item"]["credit_cost"]).to eq(100)
      end

      it "rejects a missing marketplace item parameter" do
        expect {
          post "/api/v1/marketplace_items",
               params: {}, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:bad_request)
        expect(json_body["error"]["code"]).to eq("invalid_request")
      end

      it "rejects an item without a name" do
        valid_params[:marketplace_item].delete(:name)

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_body["error"]["code"]).to eq("validation_failed")
      end

      it "rejects a whitespace-only name" do
        valid_params[:marketplace_item][:name] = "   "

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_body["error"]["code"]).to eq("validation_failed")
      end

      it "rejects a zero credit cost" do
        valid_params[:marketplace_item][:credit_cost] = 0

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "rejects a negative credit cost" do
        valid_params[:marketplace_item][:credit_cost] = -50

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "rejects an invalid membership tier" do
        valid_params[:marketplace_item][:required_tier] = "gold"

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "allows an item without a membership tier requirement" do
        valid_params[:marketplace_item][:required_tier] = ""

        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.to change(MarketplaceItem, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(MarketplaceItem.last.required_tier).to be_nil
      end

      it "prevents an admin from assigning an item to another tenant" do
        valid_params[:marketplace_item][:tenant_id] = other_tenant.id

        post "/api/v1/marketplace_items",
             params: valid_params, as: :json, headers: auth_headers

        expect(response).to have_http_status(:created)
        expect(MarketplaceItem.last.tenant).to eq(tenant)
        expect(MarketplaceItem.last.tenant).not_to eq(other_tenant)
      end
    end

    context "when signed in as a student" do
      before { sign_in(student) }

      it "does not allow students to create marketplace items" do
        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:forbidden)
        expect(json_body["error"]["code"]).to eq("forbidden")
      end

      it "records an audit log for unauthorized creation attempts" do
        expect {
          post "/api/v1/marketplace_items",
               params: valid_params, as: :json, headers: auth_headers
        }.to change {
          AuditLog.where(
            user: student,
            event: "authorization.denied"
          ).count
        }.by(1)

        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
