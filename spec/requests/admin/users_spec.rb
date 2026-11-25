require "rails_helper"

RSpec.describe "Admin role management", type: :request do
  let!(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:other_tenant) { Tenant.create!(name: "NYU Stern") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tenant) }
  let(:student) { User.create!(name: "Sam Student", email: "student@nyu.edu", password: "password123", role: "student", tenant: tenant) }
  let(:other_student) { User.create!(name: "Ben Student", email: "ben@nyu.edu", password: "password123", role: "student", tenant: other_tenant) }
  let(:other_admin) { User.create!(name: "Other Admin", email: "other-admin@nyu.edu", password: "password123", role: "admin", tenant: tenant) }
  let(:pending_student) do
    User.create!(name: "Pat Pending", email: "pending@nyu.edu", password: "password123",
                 requested_tenant: tenant)
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "GET /admin/users" do
    it "lists only users in the administrator's campus" do
      student
      other_student
      sign_in_as(admin)

      get admin_users_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sam Student")
      expect(response.body).not_to include("Ben Student")
    end

    it "rejects signed-out visitors" do
      get admin_users_path

      expect(response).to redirect_to(login_path)
    end

    it "shows campus requests to the matching administrator" do
      pending_student
      other_request = User.create!(email: "other-pending@nyu.edu", password: "password123",
                                   requested_tenant: other_tenant)
      sign_in_as(admin)

      get admin_users_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Pat Pending")
      expect(response.body).to include("Approve campus")
      expect(response.body).not_to include(other_request.email)
    end
  end

  describe "PATCH /admin/users/:id/approve_campus" do
    it "assigns the requested campus and records the approval" do
      sign_in_as(admin)

      expect {
        patch approve_campus_admin_user_path(pending_student)
      }.to change { AuditLog.where(event: "campus.approved").count }.by(1)

      expect(response).to redirect_to(admin_users_path)
      expect(pending_student.reload.tenant).to eq(tenant)
      expect(pending_student.requested_tenant).to be_nil
    end

    it "does not let an administrator approve another campus's request" do
      other_request = User.create!(email: "other-pending@nyu.edu", password: "password123",
                                   requested_tenant: other_tenant)
      sign_in_as(admin)

      patch approve_campus_admin_user_path(other_request)

      expect(response).to redirect_to(root_path)
      expect(other_request.reload.tenant).to be_nil
      expect(other_request.requested_tenant).to eq(other_tenant)
    end

    it "requires an administrator" do
      sign_in_as(student)

      patch approve_campus_admin_user_path(pending_student)

      expect(response).to redirect_to(root_path)
      expect(pending_student.reload.tenant).to be_nil
    end

    it "allows a system administrator to approve a request from any campus" do
      system_admin = User.create!(email: "system@nyu.edu", password: "password123", role: "admin")
      sign_in_as(system_admin)

      patch approve_campus_admin_user_path(pending_student)

      expect(response).to redirect_to(admin_users_path)
      expect(pending_student.reload.tenant).to eq(tenant)
    end
  end

  describe "PATCH /admin/users/:id" do
    it "lets an admin make a student a dispute moderator" do
      sign_in_as(admin)

      patch admin_user_path(student), params: { user: { role: "moderator" } }

      expect(response).to redirect_to(admin_users_path)
      expect(student.reload.role).to eq("moderator")
    end

    it "assigns a permitted role and records an audit event" do
      sign_in_as(admin)

      expect {
        patch admin_user_path(student), params: { user: { role: "merchant" } }
      }.to change { AuditLog.where(event: "role.changed").count }.by(1)

      expect(response).to redirect_to(admin_users_path)
      expect(student.reload.role).to eq("merchant")
    end

    it "rejects an attempt to grant administrator privileges" do
      sign_in_as(admin)

      expect {
        patch admin_user_path(student), params: { user: { role: "admin" } }
      }.not_to change { AuditLog.where(event: "role.changed").count }

      expect(response).to have_http_status(:unprocessable_content)
      expect(student.reload.role).to eq("student")
    end

    it "rejects roles outside the permitted role list" do
      sign_in_as(admin)

      expect {
        patch admin_user_path(student), params: { user: { role: "superuser" } }
      }.not_to change { student.reload.role }

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "rejects cross-campus role changes" do
      sign_in_as(admin)

      expect {
        patch admin_user_path(other_student), params: { user: { role: "merchant" } }
      }.not_to change { other_student.reload.role }

      expect(response).to redirect_to(root_path)
    end

    it "protects administrator accounts from role modification" do
      sign_in_as(admin)

      expect {
        patch admin_user_path(other_admin), params: { user: { role: "student" } }
      }.not_to change { other_admin.reload.role }

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
