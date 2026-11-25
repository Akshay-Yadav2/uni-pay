require "rails_helper"

RSpec.describe EmailConfirmation do
  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:user) { User.create!(email: "student@nyu.edu", password: "password123", tenant: tenant) }

  it "confirms the address with a token made for it" do
    outcome, confirmed = described_class.confirm!(described_class.token_for(user))

    expect(outcome).to eq(:confirmed)
    expect(confirmed).to eq(user)
    expect(user.reload).to be_email_confirmed
  end

  it "says so when the address was already confirmed" do
    token = described_class.token_for(user)
    described_class.confirm!(token)

    expect(described_class.confirm!(token).first).to eq(:already_confirmed)
  end

  it "rejects a token after 24 hours" do
    token = described_class.token_for(user)

    travel 25.hours do
      expect(described_class.confirm!(token).first).to eq(:invalid)
    end
  end

  it "rejects a token issued for an address the student has since changed" do
    token = described_class.token_for(user)
    user.update!(email: "renamed@nyu.edu")

    expect(described_class.confirm!(token).first).to eq(:invalid)
    expect(user.reload).not_to be_email_confirmed
  end

  it "rejects anything that is not a token we signed" do
    expect(described_class.confirm!("forged").first).to eq(:invalid)
    expect(described_class.confirm!(nil).first).to eq(:invalid)
  end

  describe ".too_soon_for?" do
    it "is true within a minute of the last request" do
      described_class.record_request(user)

      expect(described_class.too_soon_for?(user)).to be(true)
    end

    it "is false after a minute" do
      described_class.record_request(user)

      travel 61.seconds do
        expect(described_class.too_soon_for?(user)).to be(false)
      end
    end
  end
end
