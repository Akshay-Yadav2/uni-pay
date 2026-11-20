require "rails_helper"

RSpec.describe "Admin audit log", type: :request do
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin") }
  let(:student) { User.create!(name: "Akshay Yadav", email: "ay3417@nyu.edu", password: "password123") }
  let(:merchant) { User.create!(name: "Mo Merchant", email: "merchant@nyu.edu", password: "password123", role: "merchant") }

  let!(:login) do
    AuditLog.create!(user: student, event: "auth.login", ip_address: "10.0.0.5",
                     created_at: Time.zone.parse("2026-10-20 09:00"))
  end
  let!(:upgrade) do
    AuditLog.create!(user: student, event: "tier.upgrade", ip_address: "10.0.0.5",
                     record_type: "User", record_id: student.id,
                     audited_changes: { "tier" => %w[free vip] },
                     created_at: Time.zone.parse("2026-10-21 10:15"))
  end

  def sign_in_as(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "GET /admin/audit_logs" do
    context "as an admin" do
      before { sign_in_as(admin) }

      it "lists entries newest first" do
        get admin_audit_logs_path
        expect(response).to have_http_status(:ok)
        table = response.body[/<table id="audit-log-table">.*<\/table>/m]
        # The admin's own sign-in is now logged too, so compare the two seeded entries by time.
        expect(table.index("2026-10-21 10:15")).to be < table.index("2026-10-20 09:00")
      end

      it "filters by event type" do
        get admin_audit_logs_path, params: { event: "tier.upgrade" }
        expect(response.body).to include("tier.upgrade")
        expect(response.body.scan("<tr class=\"audit-entry\"").size).to eq(1)
      end

      it "filters by user email and date range" do
        get admin_audit_logs_path, params: { email: "ay3417@nyu.edu", from: "2026-10-21", to: "2026-10-21" }
        expect(response.body.scan("<tr class=\"audit-entry\"").size).to eq(1)
        expect(response.body).to include("tier.upgrade")
      end

      it "shows an empty state when nothing matches" do
        get admin_audit_logs_path, params: { email: "nobody@nyu.edu" }
        expect(response.body).to include("No audit log entries match these filters")
      end

      it "rejects an end date before the start date" do
        get admin_audit_logs_path, params: { from: "2026-10-24", to: "2026-10-20" }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("End date must be after start date")
      end

      it "shows 50 entries per page with a link to the next page" do
        55.times { |i| AuditLog.create!(user: student, event: "auth.login", ip_address: "10.0.0.9", created_at: i.minutes.ago) }
        get admin_audit_logs_path
        expect(response.body.scan("<tr class=\"audit-entry\"").size).to eq(50)
        expect(response.body).to include(">Next<")

        # 55 new + 2 seeded + the admin's own sign-in = 58, so page 2 has 8.
        get admin_audit_logs_path, params: { page: 2 }
        expect(response.body.scan("<tr class=\"audit-entry\"").size).to eq(8)
        expect(response.body).to include(">Previous<")
      end

      it "does not offer edit or delete controls" do
        get admin_audit_logs_path
        expect(response.body).not_to include("Delete")
        expect(response.body).not_to include(">Edit<")
      end
    end

    context "as a non-admin" do
      [ :student, :merchant ].each do |role|
        it "redirects a #{role} away and records the denied attempt" do
          user = public_send(role)
          sign_in_as(user)

          expect { get admin_audit_logs_path }
            .to change { AuditLog.where(event: "authorization.denied", user: user).count }.by(1)
          expect(response).to redirect_to(root_path)
          expect(flash[:alert]).to eq("You are not authorized to access this page")
        end
      end
    end

    context "when signed out" do
      it "sends the visitor to the login page" do
        get admin_audit_logs_path
        expect(response).to redirect_to(login_path)
      end
    end
  end

  describe "GET /admin/audit_logs/:id" do
    it "shows the source IP and what changed" do
      sign_in_as(admin)
      get admin_audit_log_path(upgrade)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Source IP: 10.0.0.5", "tier", "free", "vip", "Back to audit log")
    end

    it "is not available to students" do
      sign_in_as(student)
      get admin_audit_log_path(upgrade)
      expect(response).to redirect_to(root_path)
    end
  end
end
