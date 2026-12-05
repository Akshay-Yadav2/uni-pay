require "rails_helper"

RSpec.describe "Email confirmation", type: :request do
  include ActiveJob::TestHelper

  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }

  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  describe "asking for a confirmation email" do
    it "needs a signed-in student" do
      post email_confirmation_path

      expect(response).to redirect_to(login_path)
    end

    context "when signed in" do
      before { sign_in(student) }

      it "queues the email and says where it went" do
        expect { post email_confirmation_path }.to have_enqueued_job(DeliverEmailConfirmationJob).with(student.id)

        expect(response).to redirect_to(receipts_path)
        expect(flash[:notice]).to eq("Confirmation email sent to student@nyu.edu")
      end

      it "refuses a second request within a minute" do
        post email_confirmation_path

        expect { post email_confirmation_path }.not_to have_enqueued_job(DeliverEmailConfirmationJob)
        expect(flash[:alert]).to eq("Please wait a minute before asking for another confirmation email.")
      end

      it "does nothing for an address that is already confirmed" do
        student.update!(email_confirmed_at: Time.current)

        expect { post email_confirmation_path }.not_to have_enqueued_job(DeliverEmailConfirmationJob)
        expect(flash[:notice]).to eq("Your email address is already confirmed.")
      end
    end
  end

  describe "following the link" do
    it "confirms the address without needing to be signed in" do
      get email_confirmation_path(token: EmailConfirmation.token_for(student))

      expect(response).to redirect_to(login_path)
      expect(flash[:notice]).to eq("Email confirmed. Receipts will now be emailed to you.")
      expect(student.reload).to be_email_confirmed
    end

    it "takes a signed-in student back to their receipts" do
      sign_in(student)

      get email_confirmation_path(token: EmailConfirmation.token_for(student))

      expect(response).to redirect_to(receipts_path)
    end

    it "rejects a bad token" do
      get email_confirmation_path(token: "forged")

      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("That confirmation link is invalid or has expired.")
      expect(student.reload).not_to be_email_confirmed
    end
  end

  describe "the receipts page" do
    before { sign_in(student) }

    it "offers to send a confirmation email while the address is unconfirmed" do
      get receipts_path

      expect(response.body).to include("Confirm your email address to get receipts.")
      expect(response.body).to include("Send confirmation email")
    end

    it "does not nag once the address is confirmed" do
      student.update!(email_confirmed_at: Time.current)

      get receipts_path

      expect(response.body).not_to include("Send confirmation email")
    end
  end
end
