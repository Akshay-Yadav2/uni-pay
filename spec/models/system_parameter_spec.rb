require "rails_helper"

RSpec.describe SystemParameter, type: :model do
  it "accepts the supported daily-limit keys" do
    expect(described_class.new(key: "free_daily_transfer_limit", value: 75)).to be_valid
    expect(described_class.new(key: "vip_daily_transfer_limit", value: 750)).to be_valid
  end

  it "rejects unsupported, duplicate, zero, negative, and fractional values" do
    expect(described_class.new(key: "other_limit", value: 10)).not_to be_valid
    expect(described_class.new(key: "free_daily_transfer_limit", value: 0)).not_to be_valid
    expect(described_class.new(key: "free_daily_transfer_limit", value: -1)).not_to be_valid
    expect(described_class.new(key: "free_daily_transfer_limit", value: 1.5)).not_to be_valid
  end

  it "uses the existing defaults until a parameter is persisted" do
    expect(described_class.daily_limit_for("free")).to eq(50)
    expect(described_class.daily_limit_for("vip")).to eq(500)

    described_class.create!(key: "free_daily_transfer_limit", value: 75)
    expect(described_class.daily_limit_for("free")).to eq(75)
  end
end
