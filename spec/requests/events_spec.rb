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

    context "when details are missing or wrong" do
      before { sign_in(organizer) }

      def body_text
        CGI.unescapeHTML(response.body)
      end

      it "rejects an event without a title and saves nothing" do
        expect { post events_path, params: event_params(title: "") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Title can't be blank")
      end

      it "rejects an event without a date" do
        expect { post events_path, params: event_params(event_date: "") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Event date can't be blank")
        expect(body_text).not_to include("Checkin closes at")
      end

      it "rejects a date that cannot be read instead of crashing" do
        expect { post events_path, params: event_params(event_date: "not a date") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Event date can't be blank")
      end

      it "rejects an event dated in the past" do
        past = 3.days.ago.strftime("%Y-%m-%dT18:00")

        expect { post events_path, params: event_params(event_date: past) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Event date must be in the future")
      end

      it "rejects a check-in reward that is not a positive number" do
        expect { post events_path, params: event_params(credit_amount: "0") }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Credit amount must be greater than 0")
      end

      it "rejects a check-in reward above the maximum" do
        too_much = (Event::MAX_CREDIT_AMOUNT + 1).to_s

        expect { post events_path, params: event_params(credit_amount: too_much) }.not_to change(Event, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(body_text).to include("Credit amount must be less than or equal to #{Event::MAX_CREDIT_AMOUNT}")
      end

      it "keeps what the organizer typed so they can fix it" do
        post events_path, params: event_params(title: "", description: "Food and music")

        expect(body_text).to include("Food and music")
      end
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

  describe "the check-in link in the QR code" do
    it "opens the existing check-in page for students of that campus" do
      sign_in(organizer)
      post events_path, params: event_params
      event = Event.last

      delete logout_path
      sign_in(student)
      get checkin_path(event.checkin_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Fall Festival")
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

    it "shows a QR code image for the event" do
      sign_in(organizer)

      get event_path(event)

      expect(response.body).to include('class="qr-code"')
      expect(response.body).to include('src="data:image/png;base64,')
      expect(response.body).to include("QR code for Fall Festival")
    end

    it "shows the check-in link the QR code points to" do
      sign_in(organizer)

      get event_path(event)

      expect(response.body).to include(checkin_url(event.checkin_token))
    end

    it "gives every event a different QR code" do
      other = Event.create!(title: "Career Fair", event_date: 9.days.from_now, tenant: tenant,
                            checkin_closes_at: 10.days.from_now)
      sign_in(organizer)

      get event_path(event)
      first_image = response.body[/src="(data:image\/png;base64,[^"]+)"/, 1]
      get event_path(other)
      second_image = response.body[/src="(data:image\/png;base64,[^"]+)"/, 1]

      expect(first_image).to be_present
      expect(first_image).not_to eq(second_image)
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
