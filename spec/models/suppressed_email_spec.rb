require "rails_helper"

RSpec.describe SuppressedEmail, type: :model do
  it "needs an address" do
    expect(SuppressedEmail.new(suppressed_at: Time.current)).not_to be_valid
  end

  it "holds one row per address" do
    SuppressedEmail.create!(address: "rs10248@nyu.edu", reason: "bounce", suppressed_at: Time.current)

    expect(SuppressedEmail.new(address: "rs10248@nyu.edu", suppressed_at: Time.current)).not_to be_valid
  end

  describe ".suppressed?" do
    it "recognises an address that has bounced" do
      SuppressedEmail.create!(address: "rs10248@nyu.edu", reason: "bounce", suppressed_at: Time.current)

      expect(SuppressedEmail.suppressed?("rs10248@nyu.edu")).to be(true)
      expect(SuppressedEmail.suppressed?("someone-else@nyu.edu")).to be(false)
    end

    it "does not care about capitalisation" do
      SuppressedEmail.create!(address: "rs10248@nyu.edu", reason: "bounce", suppressed_at: Time.current)

      expect(SuppressedEmail.suppressed?("RS10248@NYU.EDU")).to be(true)
    end
  end
end
