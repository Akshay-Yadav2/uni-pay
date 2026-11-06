
require "rails_helper"

RSpec.describe "Student registration", type: :request do
  describe "GET /signup" do
    it "displays the NYU student signup page" do
      get "/signup"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sign up")
    end
  end

  describe "POST /signup" do
    it "creates an account with valid NYU student details" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student",
            email: "student@nyu.edu",
            password: "Password123!",
            password_confirmation: "Password123!"
          }
        }
      }.to change(User, :count).by(1)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(dashboard_path)

      follow_redirect!

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Welcome, Test Student!")
    end
  end

  describe "POST /signup with invalid details" do
    it "rejects a non-NYU email address" do
      expect {
        post "/signup", params: {
          user: {
            name: "Test Student",
            email: "student@gmail.com",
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
            password: "Password456!",
            password_confirmation: "Password456!"
          }
        }
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
