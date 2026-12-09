require "rails_helper"

RSpec.describe "Small fixes", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }

  def person(email, role: "student", balance: 100)
    User.create!(name: email.split("@").first.titleize, email: email, password: "password123",
                 role: role, tenant: tandon).tap { |user| user.create_wallet!(balance: balance) }
  end

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "checking in before an event starts" do
    let(:student) { person("sam@nyu.edu") }
    let(:event) do
      Event.create!(title: "Tomorrow Talk", tenant: tandon, event_date: 1.day.from_now,
                    checkin_closes_at: 1.day.from_now + 3.hours, credit_amount: 20)
    end

    it "pays nothing until shortly before the start" do
      sign_in(student)
      expect { post checkin_path(event.checkin_token) }.not_to(change { student.wallet.reload.balance })
      follow_redirect!
      expect(response.body).to include("Check-in for Tomorrow Talk opens")
      expect(response.parsed_body.css("form").map { |f| f["action"] }).not_to include(checkin_path(event.checkin_token))
    end

    it "opens a few minutes early so students at the door can scan" do
      event.update!(event_date: 10.minutes.from_now)
      sign_in(student)
      expect { post checkin_path(event.checkin_token) }.to change { student.wallet.reload.balance }.by(20)
    end

    it "tells API clients it has not started" do
      expect(event.check_in!(student)).to eq(:not_started)
      expect(event.checkin_status_for(student)).to eq(:not_started)
    end
  end

  describe "reversing a transfer" do
    let(:sender) { person("sender@nyu.edu") }
    let(:recipient) { person("recipient@nyu.edu") }
    let(:moderator) { person("mod@nyu.edu", role: "moderator") }

    it "refunds the platform fee with the credits" do
      transfer = Transfer.create!(sender: sender, recipient: recipient, amount: 50)
      transfer.complete!
      expect(transfer.fee).to be_positive
      expect(sender.wallet.reload.balance).to eq(100 - 50 - transfer.fee)

      dispute = Dispute.create!(transfer: transfer, opened_by: sender, reason: "Wrong person")
      expect(TransferReversal.new(dispute, admin: moderator, note: "Confirmed", ip_address: "127.0.0.1").call).to be(true)

      expect(sender.wallet.reload.balance).to eq(100)
      expect(recipient.wallet.reload.balance).to eq(100)
      expect(sender.wallet.ledger_entries.pluck(:description)).to include("Fee refund for transfer #{transfer.reference}")
    end
  end

  describe "site icon" do
    it "serves a favicon and an Uni Pay icon instead of the Rails default" do
      expect(Rails.public_path.join("favicon.ico")).to exist
      expect(Rails.public_path.join("icon.svg").read).not_to include('fill="red"')
    end
  end

  describe "old scaffold pages" do
    it "no longer routes courses, students, enrollments or instructors" do
      %w[/courses /students /enrollments /instructors].each do |path|
        expect(Rails.application.routes.recognize_path(path)).not_to be_present
      rescue ActionController::RoutingError
        next
      end
      expect(defined?(Course)).to be_nil
    end
  end
end
