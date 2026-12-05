require "rails_helper"

RSpec.describe "Password reset", type: :request do
  let!(:student) do
    User.create!(name: "Test Student", email: "student@nyu.edu", password: "OldPassword123!")
  end

  before do
    ActiveJob::Base.queue_adapter = :test
    clear_enqueued_jobs
  end

  it "links to the reset flow from login" do
    get login_path
    expect(response.parsed_body.at_css('a[href="/password_reset/new"]')&.text).to include("Forgot password?")
  end

  it "accepts known and unknown addresses with the same response, and only emails the known address" do
    post password_reset_path, params: { email: student.email }
    expect(response).to redirect_to(login_path)
    expect(enqueued_jobs.size).to eq(1)
    known_notice = flash[:notice]

    post password_reset_path, params: { email: "absent@nyu.edu" }
    expect(response).to redirect_to(login_path)
    expect(flash[:notice]).to eq(known_notice)
    expect(enqueued_jobs.size).to eq(1)

    post password_reset_path, params: { email: student.email }
    expect(response).to redirect_to(login_path)
    expect(enqueued_jobs.size).to eq(1)
  end

  it "changes the password using a valid link and cannot use that link again" do
    token = PasswordReset.token_for(student)
    get edit_password_reset_path(token: token)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("New password")

    patch password_reset_path, params: { token: token, password: "NewPassword456!",
                                         password_confirmation: "NewPassword456!" }
    expect(response).to redirect_to(login_path)
    expect(student.reload.authenticate("NewPassword456!")).to be_truthy

    get edit_password_reset_path(token: token)
    expect(response).to redirect_to(new_password_reset_path)
  end

  it "rejects expired or altered links" do
    token = PasswordReset.token_for(student)
    travel 31.minutes do
      get edit_password_reset_path(token: token)
      expect(response).to redirect_to(new_password_reset_path)
    end

    patch password_reset_path, params: { token: "invalid", password: "NewPassword456!",
                                         password_confirmation: "NewPassword456!" }
    expect(response).to redirect_to(new_password_reset_path)
    expect(student.reload.authenticate("OldPassword123!")).to be_truthy
  end

  it "shows validation errors without changing the password" do
    token = PasswordReset.token_for(student)
    patch password_reset_path, params: { token: token, password: "NewPassword456!",
                                         password_confirmation: "different" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Password confirmation")
    expect(student.reload.authenticate("OldPassword123!")).to be_truthy

    patch password_reset_path, params: { token: token, password: "NewPassword456!" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(student.reload.authenticate("OldPassword123!")).to be_truthy
  end
end
