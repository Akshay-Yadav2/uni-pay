require "rails_helper"

# Students can see what is coming up on their campus, but only scanning the QR code at the
# event pays the credits, so this page never shows the QR code or the check-in link.
RSpec.describe "Upcoming events for students", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Sam Student", email: "sam@nyu.edu", password: "password123", tenant: tandon) }

  def event(title, starts_in:, tenant: tandon, credits: 20)
    Event.create!(title: title, tenant: tenant, event_date: starts_in.from_now,
                  checkin_closes_at: starts_in.from_now + 3.hours, credit_amount: credits)
  end

  def sign_in(user = student)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def links
    response.parsed_body.css("a").map { |a| a["href"] }
  end

  it "links students to the page from the dashboard" do
    sign_in
    get dashboard_path

    expect(links).to include(upcoming_events_path)
  end

  it "lists the campus events still to come, soonest first, with the credits they pay" do
    event("Career Fair", starts_in: 3.days, credits: 30)
    event("Demo Day Mixer", starts_in: 1.day, credits: 25)
    sign_in

    get upcoming_events_path

    expect(response).to have_http_status(:ok)
    titles = response.parsed_body.css("#upcoming-events .row-title").map { |t| t.text.squish }
    expect(titles).to eq([ "Demo Day Mixer", "Career Fair" ])
    expect(response.body).to include("25 credits", "30 credits")
  end

  it "leaves out events that are over and events on other campuses" do
    Event.create!(title: "Last Week Talk", tenant: tandon, event_date: 7.days.ago,
                  checkin_closes_at: 6.days.ago, credit_amount: 10)
    event("Stern Social", starts_in: 1.day, tenant: Tenant.create!(name: "NYU Stern"))
    sign_in

    get upcoming_events_path

    expect(response.body).not_to include("Last Week Talk", "Stern Social")
    expect(response.body).to include("No upcoming events")
  end

  it "says when check-in opens, or that it is open now, without showing the QR code or check-in link" do
    later = event("Tomorrow Talk", starts_in: 1.day)
    now = event("Hack Night", starts_in: 5.minutes)
    sign_in

    get upcoming_events_path

    expect(response.body).to include("Check-in opens on", "Check-in is open now")
    expect(links).not_to include(checkin_path(later.checkin_token), checkin_path(now.checkin_token),
                                 event_path(later), event_path(now))
    expect(response.body).not_to include(later.checkin_token, now.checkin_token)
    expect(response.parsed_body.css("img.qr-code")).to be_empty
  end

  it "skips events saved without a date instead of erroring" do
    Event.create!(title: "Undated Social", tenant: tandon, event_date: nil,
                  checkin_closes_at: 1.day.from_now, credit_amount: 10)
    event("Hack Night", starts_in: 5.minutes)
    sign_in

    get upcoming_events_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Hack Night")
    expect(response.body).not_to include("Undated Social")
  end

  it "marks events the student already checked in to" do
    mixer = event("Hack Night", starts_in: 5.minutes)
    mixer.check_in!(student)
    sign_in

    get upcoming_events_path

    expect(response.body).to include("Checked in")
  end

  it "sends guests to sign in" do
    get upcoming_events_path

    expect(response).to redirect_to(login_path)
  end
end
