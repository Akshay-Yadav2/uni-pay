# Create Campus Events with QR Codes

## 1. Design Document

**User Story 1:** As an event organizer, I want to create a new campus event with a title and date so that students know what is happening.

**User Story 2:** As an event organizer, I want the system to automatically generate a unique QR code for my event upon creation so that students can check in quickly.

**User Story 3:** As an event organizer, I want to be blocked from creating an event with missing details so that incomplete events do not appear on the campus calendar.

### Acceptance Criteria

- **(Happy Path)** Given valid event details, when submitted, the event is saved to the database, and the user is redirected to the event page where the QR code image is displayed.
- **(Sad Path)** Given an event submission missing the title, the system rejects the form and displays a "Title can't be blank" validation error.
- **(Edge Case)** Given an event submission where the event date is set in the past, the system rejects the creation and shows an "Event date must be in the future" error.
- **(Edge Case)** Given an event submission with no (or an unreadable) event date, the system shows "Event date can't be blank".
- **(Access)** Only organizers (and admins) can create events, and only for their own campus; guests are sent to sign in and students are turned away.

## 2. MVC Outline

**Model**
- `Event` (existing: `title`, `description`, `event_date`, `credit_amount`, `checkin_token`, `checkin_closes_at`, `tenant_id`). The `checkin_token` is generated automatically and is unique, so every event gets its own QR code.
- Organizer rules run in the `:organizer` validation context (`event.save(context: :organizer)`): the event date is required and must be in the future, and `checkin_closes_at` defaults to 3 hours after the event starts. Events created elsewhere (existing specs create past events) are not affected.
- `User#event_organizer?` is true for organizers and admins.

**View**
- `events/new.html.erb` with `_form` (Title, Description, Event Date, credits) and `_errors` partials.
- `events/show.html.erb` shows the event, the QR code image (`img.qr-code`) and the check-in link the code opens.

**Controller / Service / Helper**
- `EventsController` (`new`, `create`, `show`) includes the `OrganizerOnly` concern. Events are always created for, and shown only to, the organizer's own campus (tenant).
- `EventQrCode` (service) draws a URL as a PNG data URL with the `rqrcode` gem.
- `EventsHelper#event_qr_code_tag` / `#event_checkin_link` build the image and the link (`/checkin/:token`, which the existing check-in feature handles).

**Routes:** `resources :events, only: [:new, :create, :show]`.

## 3. Test Approach (TDD, Red-Green-Refactor)

- **BDD (outer loop):** `features/create_campus_event.feature`; dates are computed relative to today so scenarios never go stale.
- **RSpec:** `spec/models/event_organizer_spec.rb`, `spec/models/user_event_organizer_spec.rb`, `spec/services/event_qr_code_spec.rb`, `spec/requests/events_spec.rb`.
- Sad paths: guests and students, other campus's event, missing title, missing date, unreadable date, past date, non-positive credits.

**Credit cap:** an event can pay at most `Event::MAX_CREDIT_AMOUNT` (500) credits per check-in.

**API:** `POST /api/v1/events` (title, description, event_date, credit_amount) creates an event and returns its check-in link and QR code; `GET /api/v1/events/:id` shows it. Organizers only: 401 not signed in, 403 not an organizer, 404 event from another campus, 422 validation errors. See Swagger.
