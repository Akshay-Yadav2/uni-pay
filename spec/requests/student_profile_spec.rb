
require "rails_helper"

RSpec.describe "Student profile management", type: :request do
  describe "PATCH /profile" do
    it "allows a signed-in student to update their display name" do
      student = User.create!(
        name: "Original Name",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile", params: {
        user: { name: "Updated Name" }
      }

      expect(response).to redirect_to("/profile")
      expect(student.reload.name).to eq("Updated Name")
    end

    it "rejects an empty display name" do
      student = User.create!(
        name: "Original Name",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile", params: {
        user: { name: "" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(student.reload.name).to eq("Original Name")
    end
  end
end
