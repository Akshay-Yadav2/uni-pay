
require "rails_helper"

RSpec.describe "Student registration", type: :request do
  let!(:campus) { Tenant.create!(name: "NYU Tandon") }

  describe "GET /signup" do
    it "displays the NYU student signup page" do
      get "/signup"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sign up")
      expect(response.body).to include("NYU Tandon")
    end

    it "uses the same account card and field behavior as login" do
      get signup_path

      page = response.parsed_body
      expect(page.at_css("title").text).to include("Sign up")
      expect(page.at_css(".auth-card h1").text).to eq("Sign up for Uni Pay")
      expect(page.at_css('input[name="user[email]"][autocomplete="email"]')).to be_present
      expect(page.at_css('input[name="user[password]"][autocomplete="new-password"]')).to be_present
      expect(page.at_css('a[href="/login"]')&.text).to include("Log in")
    end
  end

  describe "POST /signup" do
    it "creates an account that waits for campus approval" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student",
            email: "student@nyu.edu",
            tenant_id: campus.id,
            password: "Password123!",
            password_confirmation: "Password123!"
          }
        }
      }.to change(User, :count).by(1)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(dashboard_path)
      student = User.find_by!(email: "student@nyu.edu")
      expect(student.tenant).to be_nil
      expect(student.requested_tenant).to eq(campus)

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Your request to join NYU Tandon is pending approval")

      get marketplace_items_path
      expect(response).to redirect_to(dashboard_path)
    end
  end

  describe "POST /signup with invalid details" do
    it "rejects a missing campus" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student", email: "student@nyu.edu",
            password: "Password123!", password_confirmation: "Password123!"
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Campus must be selected")
    end

    it "rejects a campus that does not exist" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student", email: "student@nyu.edu", tenant_id: campus.id + 1000,
            password: "Password123!", password_confirmation: "Password123!"
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Campus must be selected")
    end

    it "rejects a non-NYU email address" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student",
            email: "student@gmail.com",
            tenant_id: campus.id,
            password: "Password123!",
            password_confirmation: "Password123!"
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Sign up")
    end

    it "rejects a blank password" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student",
            email: "student@nyu.edu",
            tenant_id: campus.id,
            password: "",
            password_confirmation: ""
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "rejects an email address that is already registered" do
      User.create!(
        name: "Existing Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      expect {
        post "/signup", params: {
          user: {
            name: "Another Student",
            email: "student@nyu.edu",
            tenant_id: campus.id,
            password: "Password456!",
            password_confirmation: "Password456!"
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
