
require "rails_helper"

RSpec.describe "Student profile management", type: :request do
  describe "GET /profile role section" do
    {
      "student" => [ "Student", "Earn, spend and send credits" ],
      "organizer" => [ "Organizer", "Create campus events" ],
      "merchant" => [ "Merchant", "checkout terminal" ],
      "moderator" => [ "Moderator", "Review disputes" ],
      "admin" => [ "Admin", "Approve campuses" ]
    }.each do |role, (label, hint)|
      it "shows a #{role} their role and what it allows" do
        User.create!(name: "Pat Person", email: "pat@nyu.edu", password: "Password123!", role: role)
        post "/login", params: { email: "pat@nyu.edu", password: "Password123!" }

        get "/profile"

        section = response.parsed_body.at_css("section.role-section")
        expect(section).to be_present
        expect(section.at_css("h2").text).to eq("Your role")
        expect(section.at_css(".role-name").text).to eq(label)
        expect(section.text).to include(hint)
      end
    end

    it "shows the role of a VIP student as a student, not as their plan" do
      User.create!(name: "Vee Student", email: "vee@nyu.edu", password: "Password123!", tier: "vip")
      post "/login", params: { email: "vee@nyu.edu", password: "Password123!" }

      get "/profile"

      expect(response.parsed_body.at_css("section.role-section .role-name").text).to eq("Student")
    end
  end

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

    it "shows an error message when the display name is empty" do
      User.create!(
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
      expect(response.parsed_body.text).to include("Name can't be blank")
    end
  end

  describe "PATCH /profile/password" do
    it "allows a student to change their password using the correct current password" do
      student = User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile/password", params: {
        current_password: "Password123!",
        password: "NewPassword456!",
        password_confirmation: "NewPassword456!"
      }

      expect(response).to redirect_to("/profile")
      expect(student.reload.authenticate("NewPassword456!")).to be_truthy
      expect(student.authenticate("Password123!")).to be_falsey
    end

    it "rejects an incorrect current password" do
      student = User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile/password", params: {
        current_password: "WrongPassword",
        password: "NewPassword456!",
        password_confirmation: "NewPassword456!"
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.text).to include("Current password is incorrect")
      expect(student.reload.authenticate("Password123!")).to be_truthy
      expect(student.authenticate("NewPassword456!")).to be_falsey
    end

    it "rejects a blank new password" do
      student = User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile/password", params: {
        current_password: "Password123!",
        password: "",
        password_confirmation: ""
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.text).to include("Password can't be blank")
      expect(student.reload.authenticate("Password123!")).to be_truthy
    end

    it "rejects mismatched password confirmation" do
      student = User.create!(
        name: "Test Student",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      patch "/profile/password", params: {
        current_password: "Password123!",
        password: "NewPassword456!",
        password_confirmation: "DifferentPassword789!"
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.text).to include("Password confirmation doesn't match Password")
      expect(student.reload.authenticate("Password123!")).to be_truthy
      expect(student.authenticate("NewPassword456!")).to be_falsey
    end
  end

  describe "GET /profile/edit" do
    it "shows the display name editing form for a signed-in student" do
      User.create!(
        name: "Original Name",
        email: "student@nyu.edu",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      post "/login", params: {
        email: "student@nyu.edu",
        password: "Password123!"
      }

      get "/profile/edit"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.text).to include("Display name")
      expect(
        response.parsed_body.at_css('input[type="submit"][value="Save changes"]')
      ).not_to be_nil
    end
  end

  describe "GET /profile/password" do
    it "shows the password change form for a signed-in student" do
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

      get "/profile/password"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.text).to include("Current password")
      expect(response.parsed_body.text).to include("New password")
      expect(response.parsed_body.text).to include("Confirm new password")
      expect(
        response.parsed_body.at_css('input[type="submit"][value="Update password"]')
      ).not_to be_nil
    end
  end
end
