1. Design Document

User Story 1: As an event organizer, I want to create a new campus event with a title and date so that students know what is happening.

User Story 2: As an event organizer, I want the system to automatically generate a unique QR code for my event upon creation so that students can check in quickly.

User Story 3: As an event organizer, I want to be blocked from creating an event with missing details so that incomplete events do not appear on the campus calendar.

Acceptance Criteria:

(Happy Path) Given valid event details, when submitted, the event is saved to the database, and the user is redirected to the event page where the QR code image is displayed.

(Sad Path) Given an event submission missing the title, the system rejects the form and displays a "Title can't be blank" validation error.

(Edge Case) Given an event submission where the event date is set in the past, the system rejects the creation and shows an "Event date must be in the future" error.


2. MVC Outline 

Model: An Event model with title:string, description:text, event_date:datetime, and qr_code_url:string attributes.

View: An events/new.html.erb form view and an events/show.html.erb view that renders the generated QR code.

Controller: An EventsController with new, create, and show actions
