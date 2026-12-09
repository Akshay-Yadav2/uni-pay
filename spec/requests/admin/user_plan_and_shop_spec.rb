require "rails_helper"

# Campus admins can move a person between the Free and VIP plans in both directions, and link a
# merchant to the shop they work at, from the same Edit page as the role. Admin accounts stay locked.
RSpec.describe "Admin changes a user's plan and shop", type: :request do
  let!(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let!(:other_tenant) { Tenant.create!(name: "NYU Stern") }
  let!(:cafe) { Merchant.create!(tenant: tenant, name: "Tandon Cafe") }
  let!(:stern_shop) { Merchant.create!(tenant: other_tenant, name: "Stern Store") }
  let(:admin) { User.create!(name: "Ada Admin", email: "admin@nyu.edu", password: "password123", role: "admin", tenant: tenant) }
  let(:student) { User.create!(name: "Sam Student", email: "student@nyu.edu", password: "password123", tenant: tenant) }
  let(:vip_student) do
    User.create!(name: "Vera VIP", email: "vera@nyu.edu", password: "password123", tier: "vip", tenant: tenant)
  end

  before { post login_path, params: { email: admin.email, password: "password123" } }

  def edit_page
    get edit_admin_user_path(student)
    Nokogiri::HTML(response.body)
  end

  describe "the Edit page" do
    it "has a Plan choice next to the role, set to the person's current plan" do
      plan = edit_page.at_css("select[name='user[tier]']")

      expect(plan.css("option").map { |option| [ option["value"], option.text ] })
        .to eq([ %w[free Free], %w[vip VIP] ])
      expect(plan.at_css("option[selected]")["value"]).to eq("free")
    end

    it "offers only this campus's shops for merchants" do
      shop = edit_page.at_css("select[name='user[merchant_id]']")

      expect(shop.css("option").map(&:text)).to eq([ "No shop", "Tandon Cafe" ])
    end

    it "lists each person's plan on Manage users" do
      vip_student
      get admin_users_path

      expect(response.body).to include("Vera VIP (student · VIP)")
    end
  end

  describe "changing the plan" do
    it "promotes a student to VIP and records it" do
      patch admin_user_path(student), params: { user: { role: "student", tier: "vip" } }

      expect(response).to redirect_to(admin_users_path)
      expect(flash[:notice]).to eq("Sam Student is now on the VIP plan.")
      expect(student.reload.tier).to eq("vip")
      log = AuditLog.find_by!(event: "user.tier_change", record_id: student.id)
      expect(log.user).to eq(admin)
      expect(log.audited_changes).to eq("tier" => %w[free vip], "changed_by" => "admin")
    end

    it "demotes a VIP back to Free" do
      patch admin_user_path(vip_student), params: { user: { role: "student", tier: "free" } }

      expect(flash[:notice]).to eq("Vera VIP is now on the Free plan.")
      expect(vip_student.reload.tier).to eq("free")
    end

    it "refuses VIP for staff accounts" do
      patch admin_user_path(student), params: { user: { role: "moderator", tier: "vip" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(User::VIP_STUDENTS_ONLY_MESSAGE)
      expect(student.reload).to have_attributes(role: "student", tier: "free")
    end

    # The Edit page sends the Plan dropdown as it stands, so a VIP made staff arrives with tier "vip".
    it "moves a VIP to Free when made staff from the Edit page, which still sends VIP" do
      patch admin_user_path(vip_student), params: { user: { role: "moderator", tier: "vip" } }

      expect(response).to redirect_to(admin_users_path)
      expect(vip_student.reload).to have_attributes(role: "moderator", tier: "free")
    end

    it "moves a VIP to the Free plan when they become staff" do
      patch admin_user_path(vip_student), params: { user: { role: "moderator" } }

      expect(vip_student.reload).to have_attributes(role: "moderator", tier: "free")
      expect(AuditLog.find_by!(event: "user.tier_change", record_id: vip_student.id).audited_changes)
        .to include("tier" => %w[vip free])
    end

    it "rejects a plan that doesn't exist" do
      patch admin_user_path(student), params: { user: { role: "student", tier: "gold" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(student.reload.tier).to eq("free")
    end

    it "changes nothing and logs nothing when nothing changed" do
      expect {
        patch admin_user_path(student), params: { user: { role: "student", tier: "free" } }
      }.not_to change(AuditLog, :count)

      expect(flash[:notice]).to eq("No changes for Sam Student.")
    end
  end

  describe "linking a merchant to a shop" do
    it "makes someone a merchant at a shop, so they can use its checkout" do
      patch admin_user_path(student), params: { user: { role: "merchant", merchant_id: cafe.id } }

      expect(student.reload).to have_attributes(role: "merchant", merchant: cafe)
      expect(student).to be_merchant_staff
    end

    it "records shop changes in the audit log" do
      student.update!(role: "merchant")

      patch admin_user_path(student), params: { user: { role: "merchant", merchant_id: cafe.id } }

      expect(flash[:notice]).to eq("Sam Student now works at Tandon Cafe.")
      log = AuditLog.find_by!(event: "user.shop_changed", record_id: student.id)
      expect(log.user).to eq(admin)
      expect(log.audited_changes).to eq("shop" => [ nil, "Tandon Cafe" ])
    end

    it "won't link a shop on another campus" do
      patch admin_user_path(student), params: { user: { role: "merchant", merchant_id: stern_shop.id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Pick a shop on this campus.")
      expect(student.reload.merchant).to be_nil
    end

    it "unlinks the shop when a merchant gets another role" do
      student.update!(role: "merchant", merchant: cafe)

      patch admin_user_path(student), params: { user: { role: "student", merchant_id: cafe.id } }

      expect(student.reload).to have_attributes(role: "student", merchant: nil)
    end
  end

  describe "through the API" do
    let(:headers) { { "Authorization" => "Bearer #{ApiAccessToken.issue(user: admin)}" } }

    it "changes the plan on its own, keeping the role" do
      patch api_v1_admin_user_path(vip_student), params: { user: { tier: "free" } }, headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["user"]).to include("role" => "student", "tier" => "free")
    end

    it "links a merchant to a shop and returns the shop" do
      patch api_v1_admin_user_path(student), params: { user: { role: "merchant", merchant_id: cafe.id } },
                                             headers: headers, as: :json

      expect(response.parsed_body["user"]).to include("role" => "merchant", "shop" => "Tandon Cafe")
    end

    it "refuses VIP for staff with the reason" do
      patch api_v1_admin_user_path(student), params: { user: { role: "merchant", tier: "vip" } },
                                             headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body.dig("error", "details")).to eq([ User::VIP_STUDENTS_ONLY_MESSAGE ])
    end
  end

  it "still keeps admin accounts locked" do
    other_admin = User.create!(name: "Other Admin", email: "other@nyu.edu", password: "password123",
                               role: "admin", tenant: tenant)

    patch admin_user_path(other_admin), params: { user: { role: "admin", tier: "vip" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(other_admin.reload.tier).to eq("free")
  end
end
