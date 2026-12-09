require "rails_helper"

RSpec.describe "Installable app (PWA)", type: :request do
  describe "GET /manifest.json" do
    before { get "/manifest.json" }

    let(:manifest) { response.parsed_body }

    it "describes NYU Pay as a standalone app in NYU violet" do
      expect(response).to have_http_status(:ok)
      expect(manifest).to include("name" => "NYU Pay", "short_name" => "NYU Pay", "start_url" => "/",
                                  "scope" => "/", "display" => "standalone", "theme_color" => "#57068c")
    end

    it "lists the 192 and 512 icons browsers need to install it, plus a maskable one" do
      icons = manifest.fetch("icons")
      expect(icons.map { |icon| icon["sizes"] }).to include("192x192", "512x512")
      expect(icons.map { |icon| icon["purpose"] }).to include("maskable")
    end

    it "points only at icon files that exist" do
      manifest.fetch("icons").each do |icon|
        expect(Rails.public_path.join(icon["src"].delete_prefix("/"))).to exist, "missing #{icon["src"]}"
      end
    end
  end

  describe "the icons" do
    it "come in the sizes the manifest promises" do
      { "icon-192.png" => 192, "icon-512.png" => 512, "icon-maskable-512.png" => 512, "apple-touch-icon.png" => 180 }.each do |file, size|
        width, height = Rails.public_path.join("icons", file).binread[16, 8].unpack("NN")
        expect([ width, height ]).to eq([ size, size ]), "#{file} is #{width}x#{height}"
      end
    end
  end

  describe "GET /service-worker.js" do
    before { get "/service-worker.js" }

    it "serves the service worker" do
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/javascript")
    end

    it "only precaches the offline page and icons, never wallet pages or the API" do
      precache = response.body[/const PRECACHE = \[(.*?)\]/m, 1]
      expect(precache).to include("OFFLINE_URL")
      expect(response.body).to include('const OFFLINE_URL = "/offline.html"')
      expect(precache).not_to match(%r{/wallet|/api|/dashboard})
    end
  end

  it "has an offline page" do
    expect(Rails.public_path.join("offline.html").read).to include("You're offline")
  end

  describe "every page" do
    let(:campus) { Tenant.create!(name: "NYU Tandon") }

    def head_and_nav(path)
      get path
      response.parsed_body
    end

    it "links the manifest, the app icon and the install script on the login page" do
      page = head_and_nav(login_path)
      expect(page.at_css('link[rel="manifest"]')["href"]).to eq("/manifest.json")
      expect(page.at_css('link[rel="apple-touch-icon"]')["href"]).to eq("/icons/apple-touch-icon.png")
      expect(page.at_css('script[src*="pwa"]')).to be_present
    end

    it "puts a hidden Install app button at the top right of the sign-in pages" do
      button = head_and_nav(login_path).at_css(".auth-install button[data-pwa-install]")
      expect(button.text).to include("Install app")
      expect(button["hidden"]).not_to be_nil
    end

    # pwa.js shows the button in every browser (unless the app is already installed). When the
    # browser won't open its own install dialog, the button explains where its menu option is.
    it "has install steps for every kind of browser" do
      help = head_and_nav(login_path).at_css(".auth-install [data-pwa-install-help]")
      steps = help.css("[data-pwa-help]").to_h { |step| [ step["data-pwa-help"], step.text.squish ] }

      expect(steps.keys).to contain_exactly("ios", "safari", "android", "chrome", "firefox", "other")
      expect(steps["android"]).to include("Add to Home screen")
      expect(steps["chrome"]).to include("Install")
      expect(steps["firefox"]).to include("Chrome, Edge or Safari")
    end

    it "puts the Install app button in the right-hand side of the nav once signed in" do
      User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: campus)
      post "/login", params: { email: "al1234@nyu.edu", password: "password123" }

      button = head_and_nav(dashboard_path).at_css("#app-nav .nav-right button[data-pwa-install]")
      expect(button).to be_present
    end
  end
end
