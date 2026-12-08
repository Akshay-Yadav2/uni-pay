
require "rails_helper"

RSpec.describe "Marketplace items", type: :request do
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

  def create_item(tenant:, name:, cost:, tier: nil, listed: true, image_url: nil)
    MarketplaceItem.create!(
      tenant: tenant,
      name: name,
      credit_cost: cost,
      required_tier: tier,
      listed: listed,
      image_url: image_url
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

      it "shows the listing image when the item has one" do
        create_item(tenant: tenant, name: "NYU Hoodie", cost: 100, image_url: "https://example.com/hoodie.jpg")

        get marketplace_items_path

        expect(response.body).to include('src="https://example.com/hoodie.jpg"')
        expect(response.body).to include('alt="NYU Hoodie"')
      end

      it "shows a placeholder when the item has no image" do
        create_item(tenant: tenant, name: "Coffee voucher", cost: 15)

        get marketplace_items_path

        expect(response.body).to include("item-art-placeholder")
        expect(response.body).not_to include("item-photo")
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

  describe "GET /marketplace_items/new" do
    let(:admin) do
      User.create!(
        email: "admin@nyu.edu",
        password: "password123",
        role: "admin",
        tier: "free",
        tenant: tenant
      )
    end

    context "when signed in as an admin" do
      before { sign_in(admin) }

      it "allows the admin to access the new item form" do
        get new_marketplace_item_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Create Marketplace Item")
      end
    end

    context "when signed in as a student" do
      before { sign_in(user) }

      it "denies access to the new item form" do
        get new_marketplace_item_path

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to include("not authorized")
      end
    end
  end

  describe "POST /marketplace_items" do
    let(:admin) do
      User.create!(
        email: "admin@nyu.edu",
        password: "password123",
        role: "admin",
        tier: "free",
        tenant: tenant
      )
    end

    context "when signed in as an admin" do
      before { sign_in(admin) }

      let(:valid_params) do
        {
          marketplace_item: {
            name: "NYU Hoodie",
            credit_cost: 100,
            required_tier: "free"
          }
        }
      end

      it "creates a marketplace item for the admin's tenant" do
        expect {
          post marketplace_items_path, params: valid_params
        }.to change(MarketplaceItem, :count).by(1)

        item = MarketplaceItem.last

        expect(item.name).to eq("NYU Hoodie")
        expect(item.credit_cost).to eq(100)
        expect(item.tenant).to eq(tenant)
        expect(response).to redirect_to(marketplace_items_path)
        expect(flash[:notice]).to include("created")
      end

      it "saves an image link with the item" do
        params = valid_params.deep_dup
        params[:marketplace_item][:image_url] = "https://example.com/hoodie.jpg"

        post marketplace_items_path, params: params

        expect(MarketplaceItem.last.image_url).to eq("https://example.com/hoodie.jpg")
      end

      it "does not create an item with an image that is not a link" do
        params = valid_params.deep_dup
        params[:marketplace_item][:image_url] = "hoodie picture"

        expect {
          post marketplace_items_path, params: params
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Image link must be a link starting with http:// or https://")
      end

      it "does not create an item with a missing name" do
        invalid_params = valid_params.deep_dup
        invalid_params[:marketplace_item][:name] = ""

        expect {
          post marketplace_items_path, params: invalid_params
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Name")
      end

      it "does not create an item with an invalid credit cost" do
        invalid_params = valid_params.deep_dup
        invalid_params[:marketplace_item][:credit_cost] = 0

        expect {
          post marketplace_items_path, params: invalid_params
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Credit cost")
      end
    end

    context "when signed in as a student" do
      before { sign_in(user) }

      it "does not allow the student to create a marketplace item" do
        expect {
          post marketplace_items_path, params: {
            marketplace_item: {
              name: "Unauthorized Hoodie",
              credit_cost: 100,
              required_tier: "free"
            }
          }
        }.not_to change(MarketplaceItem, :count)

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to include("not authorized")
      end
    end
  end
end
