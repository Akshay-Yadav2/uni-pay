require "rails_helper"

RSpec.describe "App layout", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }

  def sign_in_as(attrs = {})
    user = User.create!({ name: "Fiona Free", email: "ff1000@nyu.edu", password: "password123", tenant: tandon }.merge(attrs))
    post login_path, params: { email: user.email, password: "password123" }
    user
  end

  def app_nav
    response.body[%r{<nav id="app-nav".*?</nav>}m].to_s
  end

  it "shows the dashboard on the home page once signed in" do
    sign_in_as

    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("<h1>Dashboard</h1>")
  end

  it "sends signed-out visitors from the home page to the login page" do
    get root_path

    expect(response).to redirect_to(login_path)
  end

  it "names the app NYU Pay in the tab title" do
    get login_path

    expect(response.body).to include("<title>Log in · NYU Pay</title>")
  end

  it "gives a signed-in student tabs for home, wallet, campus and account" do
    sign_in_as

    get dashboard_path

    expect(app_nav).to include(%(href="#{dashboard_path}"), %(href="#{wallet_path}"))
    expect(app_nav).to include(%(href="#{marketplace_items_path}"), %(href="#{profile_path}"))
    expect(app_nav).to include("Home", "Wallet", "Campus", "Account")
  end

  it "marks the tab for the page being viewed" do
    sign_in_as

    get wallet_path

    expect(app_nav).to match(%r{<a aria-current="page"[^>]*href="#{wallet_path}"})
  end

  it "only shows the home and account tabs while the campus request is pending" do
    sign_in_as(tenant: nil, requested_tenant: tandon)

    get dashboard_path

    expect(app_nav).to include(%(href="#{profile_path}"))
    expect(app_nav).not_to include(%(href="#{wallet_path}"))
    expect(app_nav).not_to include(%(href="#{marketplace_items_path}"))
  end

  it "keeps the staff links in the navigation for admins" do
    sign_in_as(email: "admin1@nyu.edu", role: "admin")

    get dashboard_path

    expect(app_nav).to include("Manage users", "Audit Log", "System parameters", "Log out")
  end

  it "shows no app navigation on the login page" do
    get login_path

    expect(response.body).not_to include(%(id="app-nav"))
    expect(response.body).to include(%(class="auth-card"))
  end
end
