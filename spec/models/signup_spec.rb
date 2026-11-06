
require "rails_helper"

RSpec.describe User, type: :model do
  describe "NYU email validation" do
    it "rejects a non-NYU email address" do
      user = User.new(
        name: "Test Student",
        email: "student@gmail.com",
        password: "Password123!",
        password_confirmation: "Password123!"
      )

      expect(user).not_to be_valid
      expect(user.errors[:email]).to be_present
    end
  end
end
