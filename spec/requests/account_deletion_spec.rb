require "rails_helper"

RSpec.describe "Delete my account", type: :request do
  let!(:student) { User.create!(name: "Student", email: "student@nyu.edu", password: "Password123!") }

  before { post login_path, params: { email: student.email, password: "Password123!" } }

  it "links from Account to a confirmation page" do
    get profile_path
    expect(response.parsed_body.at_css('a[href="/profile/delete"]')&.text).to include("Delete my account")

    get delete_profile_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Current password")
    expect(response.body).to include("Delete my account")
  end

  it "requires the password and explicit confirmation" do
    delete profile_path, params: { current_password: "wrong", confirm_deletion: "1" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(student.reload.deleted_at).to be_nil

    delete profile_path, params: { current_password: "Password123!" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(student.reload.deleted_at).to be_nil
  end

  it "closes sign in, anonymizes contact details, and invalidates an API token" do
    token = ApiAccessToken.issue(user: student)

    delete profile_path, params: { current_password: "Password123!", confirm_deletion: "1" }
    expect(response).to redirect_to(login_path)
    expect(student.reload.deleted_at).to be_present
    expect(student.email).not_to eq("student@nyu.edu")
    expect(student.phone_number).to be_nil

    get profile_path
    expect(response).to redirect_to(login_path)
    post login_path, params: { email: "student@nyu.edu", password: "Password123!" }
    expect(response).to have_http_status(:unprocessable_content)
    expect { ApiAccessToken.user(token) }.to raise_error(ApiAccessToken::InvalidToken)
  end

  it "keeps wallet history but removes the account from recipient searches" do
    campus = Tenant.create!(name: "NYU Tandon")
    student.update!(tenant: campus)
    wallet = student.create_wallet!(balance: 10)
    other = User.create!(name: "Other", email: "other@nyu.edu", password: "Password123!", tenant: campus)

    delete profile_path, params: { current_password: "Password123!", confirm_deletion: "1" }

    expect(Wallet.find(wallet.id).user).to eq(student)
    expect(User.sendable_by(other)).not_to include(student)
  end
end
