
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

  def create_item(tenant:, name:, cost:, tier: nil, listed: true, image: nil)
    MarketplaceItem.create!(
      tenant: tenant,
      name: name,
      credit_cost: cost,
      required_tier: tier,
      listed: listed,
      image: image
    )
  end

  def picture_upload
    fixture_file_upload("hoodie.png", "image/png")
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

      it "shows the uploaded picture when the item has one" do
        item = create_item(tenant: tenant, name: "NYU Hoodie", cost: 100, image: picture_upload)

        get marketplace_items_path

        expect(response.body).to include(marketplace_item_image_path(item))
        expect(response.body).to include('alt="NYU Hoodie"')
      end

      it "shows a placeholder when the item has no picture" do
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

      it "shows a drag-and-drop box for the picture on the form" do
        get new_marketplace_item_path

        expect(response.body).to include("Drag a picture here")
        expect(response.body).to include('name="marketplace_item[image]"')
        expect(response.body).to include('enctype="multipart/form-data"')
      end

      it "saves an uploaded picture with the item" do
        params = valid_params.deep_dup
        params[:marketplace_item][:image] = picture_upload

        post marketplace_items_path, params: params

        item = MarketplaceItem.last
        expect(item.image?).to be(true)
        expect(item.image_content_type).to eq("image/png")
      end

      it "does not create an item when the upload is not a picture" do
        params = valid_params.deep_dup
        params[:marketplace_item][:image] = fixture_file_upload("not_a_picture.txt", "text/plain")

        expect {
          post marketplace_items_path, params: params
        }.not_to change(MarketplaceItem, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Picture must be a PNG, JPG, GIF or WebP picture")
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

  describe "GET /marketplace_items/:id/image" do
    let(:item) { create_item(tenant: tenant, name: "NYU Hoodie", cost: 100, image: picture_upload) }

    it "sends the picture to a signed-in member of the same campus" do
      sign_in(user)

      get marketplace_item_image_path(item)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("image/png")
      expect(response.body.b).to eq(file_fixture("hoodie.png").binread)
    end

    it "hides another campus's picture" do
      stern_item = create_item(tenant: other_tenant, name: "Stern Mug", cost: 30, image: picture_upload)
      sign_in(user)

      get marketplace_item_image_path(stern_item)

      expect(response).to have_http_status(:not_found)
    end

    it "returns not found for an item without a picture" do
      plain = create_item(tenant: tenant, name: "Coffee voucher", cost: 15)
      sign_in(user)

      get marketplace_item_image_path(plain)

      expect(response).to have_http_status(:not_found)
    end

    it "asks visitors to sign in" do
      get marketplace_item_image_path(item)

      expect(response).to redirect_to(login_path)
    end
  end
end
