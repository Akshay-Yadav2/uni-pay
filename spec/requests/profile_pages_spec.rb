require "rails_helper"

RSpec.describe "Account forms", type: :request do
  before do
    User.create!(name: "Student", email: "student@nyu.edu", password: "Password123!")
    post login_path, params: { email: "student@nyu.edu", password: "Password123!" }
  end

  it "shows Edit profile in the Account page style" do
    get edit_profile_path

    page = response.parsed_body
    expect(page.at_css("title").text).to include("Edit profile")
    expect(page.at_css(".profile-head .avatar")).to be_present
    expect(page.at_css("section.list-section form")).to be_present
    expect(page.at_css('main.page > p > a[href="/profile"]')&.text).to include("Back to Account")
  end

  it "shows Change password in the Account page style" do
    get profile_password_path

    page = response.parsed_body
    expect(page.at_css("title").text).to include("Change password")
    expect(page.at_css(".profile-head .avatar")).to be_present
    expect(page.at_css("section.list-section form")).to be_present
    expect(page.at_css('main.page > p > a[href="/profile"]')&.text).to include("Back to Account")
  end
end
