require "rails_helper"

RSpec.describe "Admin tenant creation", type: :request do
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:student) { User.create!(name: "Sam Student", email: "student@nyu.edu", password: "password123") }

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "GET /admin/tenants" do
    it "requires authentication" do
      get admin_tenants_path

      expect(response).to redirect_to(login_path)
    end

    it "allows an administrator to view the tenant management page" do
      sign_in_as(admin)

      get admin_tenants_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Manage Tenants", "New Tenant")
    end
  end

  describe "POST /admin/tenants" do
    it "creates a tenant for an administrator" do
      sign_in_as(admin)

      expect {
        post admin_tenants_path, params: { tenant: { name: "NYU Tandon" } }
      }.to change(Tenant, :count).by(1)

      expect(response).to redirect_to(admin_tenants_path)
      expect(Tenant.last.name).to eq("NYU Tandon")
    end

    it "rejects a non-administrator" do
      sign_in_as(student)

      expect {
        post admin_tenants_path, params: { tenant: { name: "NYU Tandon" } }
      }.not_to change(Tenant, :count)

      expect(response).to redirect_to(root_path)
    end

    it "rejects a blank tenant name" do
      sign_in_as(admin)

      expect {
        post admin_tenants_path, params: { tenant: { name: "" } }
      }.not_to change(Tenant, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Name can&#39;t be blank")
    end

    it "rejects a duplicate tenant name" do
      Tenant.create!(name: "NYU Tandon")
      sign_in_as(admin)

      expect {
        post admin_tenants_path, params: { tenant: { name: "nyu tandon" } }
      }.not_to change(Tenant, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Name has already been taken")
    end
  end
end
