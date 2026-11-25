
require "rails_helper"

RSpec.describe "Student login and logout", type: :request do
  describe "POST /login" do
    it "shows a pending student their dashboard without campus access" do
      tenant = Tenant.create!(name: "NYU Tandon")
      User.create!(email: "pending@nyu.edu", password: "Password123!", requested_tenant: tenant)

      post "/login", params: { email: "pending@nyu.edu", password: "Password123!" }

      expect(response).to redirect_to(dashboard_path)
      get dashboard_path
      expect(response.body).to include("pending approval")
      get marketplace_items_path
      expect(response).to redirect_to(dashboard_path)
    end

    it "redirects a student to the dashboard after successful login" do
      User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      expect(response).to redirect_to("/dashboard")
    end

    it "shows a required field error when the password is blank" do
      post "/login", params: {
        email: "student@nyu.edu",
        password: ""
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.text).to include("Password can't be blank")
    end
  end

  describe "Logout navigation" do
    it "shows a logout option after a student signs in" do
      User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      get "/"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Log out")
    end
  end

  describe "DELETE /logout" do
    it "logs out the student and clears their session" do
      User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      get "/"
      expect(response.body).to include("Log out")

      delete "/logout"

      expect(response).to redirect_to("/login")

      get "/"
      expect(response.body).not_to include("Log out")
    end
  end
end
