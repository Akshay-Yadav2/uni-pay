
require "rails_helper"

RSpec.describe "Student registration", type: :request do
  describe "GET /signup" do
    it "displays the NYU student signup page" do
      get "/signup"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sign up")
    end
  end
end
