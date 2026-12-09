require "rails_helper"

RSpec.describe "Admin system parameters", type: :request do
  let(:admin) { User.create!(email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123") }

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  it "allows an admin to update a supported limit and records an audit event" do
    sign_in_as(admin)

    expect {
      patch admin_system_parameters_path,
            params: { system_parameters: { free_daily_transfer_limit: "75", vip_daily_transfer_limit: "500" } }
    }.to change { AuditLog.where(event: "system_parameters.updated").count }.by(1)

    expect(response).to redirect_to(edit_admin_system_parameters_path)
    expect(SystemParameter.daily_limit_for("free")).to eq(75)
  end

  it "lets an admin lower a limit again after raising it" do
    sign_in_as(admin)

    patch admin_system_parameters_path,
          params: { system_parameters: { free_daily_transfer_limit: "100", vip_daily_transfer_limit: "800" } }
    patch admin_system_parameters_path,
          params: { system_parameters: { free_daily_transfer_limit: "30", vip_daily_transfer_limit: "400" } }

    expect(response).to redirect_to(edit_admin_system_parameters_path)
    expect(SystemParameter.daily_limit_for("free")).to eq(30)
    expect(SystemParameter.daily_limit_for("vip")).to eq(400)
    expect(AuditLog.where(event: "system_parameters.updated").count).to eq(2)
  end

  it "rejects invalid values without persisting or auditing them" do
    sign_in_as(admin)

    expect {
      patch admin_system_parameters_path,
            params: { system_parameters: { free_daily_transfer_limit: "0", vip_daily_transfer_limit: "500" } }
    }.not_to change { AuditLog.where(event: "system_parameters.updated").count }

    expect(response).to have_http_status(:unprocessable_content)
    expect(SystemParameter.daily_limit_for("free")).to eq(50)
  end

  it "rejects students" do
    sign_in_as(student)

    patch admin_system_parameters_path,
          params: { system_parameters: { free_daily_transfer_limit: "75", vip_daily_transfer_limit: "500" } }

    expect(response).to redirect_to(root_path)
  end
end
