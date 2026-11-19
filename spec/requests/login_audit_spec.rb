require "rails_helper"

RSpec.describe "Login audit trail", type: :request do
  let!(:student) { User.create!(name: "Ana Lopez", email: "ana@nyu.edu", password: "password123") }

  def log_in(email, password)
    post login_path, params: { email: email, password: password }
  end

  it "logs a successful login with the user and their IP" do
    log_in("ana@nyu.edu", "password123")

    expect(AuditLog.find_by!(event: "auth.login")).to have_attributes(user: student, ip_address: "127.0.0.1")
  end

  it "logs a wrong password against the account that was tried" do
    log_in("ana@nyu.edu", "wrong-password")

    expect(AuditLog.find_by!(event: "auth.login_failed")).to have_attributes(user: student)
    expect(AuditLog.where(event: "auth.login")).to be_empty
  end

  it "logs an unknown email with the address that was typed" do
    log_in("nobody@nyu.edu", "password123")

    entry = AuditLog.find_by!(event: "auth.login_failed")
    expect(entry.user).to be_nil
    expect(entry.audited_changes).to eq("email" => "nobody@nyu.edu")
  end
end
