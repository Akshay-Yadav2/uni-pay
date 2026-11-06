
require "rails_helper"

RSpec.describe "Student login and logout", type: :request do
  describe "POST /login" do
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
  end
end
