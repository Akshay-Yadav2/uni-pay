require "rails_helper"

RSpec.describe "Phone number verification", type: :request do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:user) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }
  let(:sms_client) do
    Class.new do
      attr_reader :messages
      attr_accessor :failing

      def initialize = (@messages = [])

      def deliver(to:, body:)
        raise StandardError, "HTTP 503 from Twilio" if failing

        @messages << { to: to, body: body }
        Struct.new(:sid).new("SM#{@messages.size}")
      end

      def last_code = @messages.last[:body][/\d{6}/]
    end.new
  end

  before { Twilio::VerificationSender.client = sms_client }
  after { Twilio::VerificationSender.client = nil }

  def sign_in(account)
    post login_path, params: { email: account.email, password: "password123" }
  end

  context "when not signed in" do
    it "sends the visitor to sign in" do
      get new_phone_verification_path

      expect(response).to redirect_to(login_path)
    end
  end

  context "when signed in" do
    before { sign_in(user) }

    it "shows the phone number form" do
      get new_phone_verification_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Phone number")
    end

    it "texts a code to the normalized number and asks for it" do
      post phone_verification_path, params: { phone_number: "(929) 555-0100" }

      expect(sms_client.messages.map { |m| m[:to] }).to eq([ "+19295550100" ])
      expect(response).to redirect_to(edit_phone_verification_path)
      expect(flash[:notice]).to eq("Code sent to ***-***-0100")
    end

    it "logs the SMS without the phone number" do
      post phone_verification_path, params: { phone_number: "9295550100" }

      entry = AuditLog.find_by!(event: "sms.sent")
      expect(entry).to have_attributes(user: user, record_type: "PhoneVerification")
      expect(entry.audited_changes.to_s).not_to include("5550100")
    end

    it "refuses a number that is not a US phone number, without texting" do
      post phone_verification_path, params: { phone_number: "12345" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Enter a 10-digit US phone number.")
      expect(sms_client.messages).to be_empty
    end

    it "refuses a second code within a minute" do
      2.times { post phone_verification_path, params: { phone_number: "9295550100" } }

      expect(response).to have_http_status(:too_many_requests)
      expect(sms_client.messages.size).to eq(1)
    end

    it "explains when Twilio could not send the code" do
      sms_client.failing = true
      post phone_verification_path, params: { phone_number: "9295550100" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("We could not send your verification code. Please try again.")
      expect(AuditLog.find_by!(event: "sms.failed").audited_changes).to eq("error" => "HTTP 503 from Twilio")
    end

    it "sends someone with no code pending back to the number form" do
      get edit_phone_verification_path

      expect(response).to redirect_to(new_phone_verification_path)
    end

    describe "entering the code" do
      before { post phone_verification_path, params: { phone_number: "9295550100" } }

      it "verifies the phone number with the right code" do
        patch phone_verification_path, params: { code: sms_client.last_code }

        expect(response).to redirect_to(profile_path)
        expect(flash[:notice]).to eq("Phone number verified.")
        expect(user.reload).to be_phone_verified
      end

      it "keeps the number unverified with a wrong code" do
        patch phone_verification_path, params: { code: "000000" }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("That code is not correct.")
        expect(user.reload).not_to be_phone_verified
      end

      it "makes the student start again after three wrong codes" do
        3.times { patch phone_verification_path, params: { code: "000000" } }

        expect(response).to redirect_to(new_phone_verification_path)
        expect(flash[:alert]).to eq("Too many wrong codes. Ask for a new one.")
      end

      it "refuses an expired code" do
        travel 11.minutes do
          patch phone_verification_path, params: { code: sms_client.last_code }
        end

        expect(response.body).to include("That code has expired. Ask for a new one.")
        expect(user.reload).not_to be_phone_verified
      end
    end

    it "never lets a student confirm another student's code" do
      other = User.create!(email: "other@nyu.edu", password: "password123", tenant: tenant)
      PhoneVerification.issue(other, "+19295550199", code: "424242", provider_sid: "SM9")

      patch phone_verification_path, params: { code: "424242" }

      expect(other.reload).not_to be_phone_verified
      expect(response).to redirect_to(new_phone_verification_path)
    end
  end
end
