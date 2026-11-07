require "rails_helper"

RSpec.describe "Campus events", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:organizer) do
    User.create!(name: "Olivia Organizer", email: "olivia@nyu.edu", password: "password123",
                 role: "organizer", tenant: tenant)
  end
  let(:student) do
    User.create!(name: "Maya Student", email: "maya@nyu.edu", password: "password123", tenant: tenant)
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  def event_params(overrides = {})
    { event: { title: "Fall Festival", description: "Food and music",
               event_date: 7.days.from_now.strftime("%Y-%m-%dT18:00") }.merge(overrides) }
  end

  describe "GET /events/new" do
    it "keeps the form private from guests" do
      get new_event_path

      expect(response).to redirect_to(login_path)
    end

    it "turns students away" do
      sign_in(student)

      get new_event_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You are not authorized to access this page")
    end

    it "shows the form to organizers" do
      sign_in(organizer)

      get new_event_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Title")
      expect(response.body).to include("Event Date")
      expect(response.body).to include("Create Event")
    end
  end

  describe "POST /events" do
    it "creates the event for the organizer's campus and shows it" do
      sign_in(organizer)

      expect { post events_path, params: event_params }.to change(Event, :count).by(1)

      event = Event.last
      expect(event).to have_attributes(title: "Fall Festival", tenant: tenant)
      expect(response).to redirect_to(event_path(event))
      expect(flash[:notice]).to eq("Event created.")
    end

    it "does not let students create events" do
      sign_in(student)

      expect { post events_path, params: event_params }.not_to change(Event, :count)
      expect(response).to redirect_to(root_path)
    end

    it "does not let guests create events" do
      expect { post events_path, params: event_params }.not_to change(Event, :count)
      expect(response).to redirect_to(login_path)
    end
  end

  describe "GET /events/:id" do
    let!(:event) do
      Event.create!(title: "Fall Festival", event_date: 7.days.from_now, tenant: tenant,
                    description: "Food and music", checkin_closes_at: 8.days.from_now)
    end

    it "shows the event to organizers of the same campus" do
      sign_in(organizer)

      get event_path(event)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Fall Festival")
      expect(response.body).to include("Food and music")
    end

    it "keeps the event page private from students" do
      sign_in(student)

      get event_path(event)

      expect(response).to redirect_to(root_path)
    end

    it "does not show another campus's event" do
      other = Event.create!(title: "Abu Dhabi Gala", event_date: 7.days.from_now,
                            checkin_closes_at: 8.days.from_now,
                            tenant: Tenant.create!(name: "NYU Abu Dhabi"))
      sign_in(organizer)

      get event_path(other)

      expect(response).to have_http_status(:not_found)
    end
  end
end
