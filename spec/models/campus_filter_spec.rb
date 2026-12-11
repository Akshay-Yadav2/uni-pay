require "rails_helper"

RSpec.describe CampusFilter do
  let!(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let!(:stern) { Tenant.create!(name: "NYU Stern") }

  it "defaults to the admin's own campus" do
    filter = described_class.new(nil, default: tandon)

    expect(filter.tenant).to eq(tandon)
    expect(filter).not_to be_all
    expect(filter.value).to eq(tandon.id.to_s)
    expect(filter.label).to eq("NYU Tandon")
  end

  it "picks another campus by id" do
    expect(described_class.new(stern.id.to_s, default: tandon).tenant).to eq(stern)
  end

  it "shows every campus for \"all\"" do
    filter = described_class.new("all", default: tandon)

    expect(filter).to be_all
    expect(filter.tenant).to be_nil
    expect(filter.value).to eq("all")
    expect(filter.label).to eq("All campuses")
  end

  it "shows every campus to an admin who has no campus of their own" do
    expect(described_class.new(nil, default: nil)).to be_all
  end

  it "falls back to the default for an unknown campus id" do
    expect(described_class.new("999999", default: tandon).tenant).to eq(tandon)
  end

  it "narrows users and campus requests to the chosen campus" do
    ana = User.create!(email: "ana@nyu.edu", password: "password123", tenant: tandon)
    ben = User.create!(email: "ben@nyu.edu", password: "password123", tenant: stern)
    pat = User.create!(email: "pat@nyu.edu", password: "password123", requested_tenant: stern)

    expect(described_class.new(nil, default: tandon).users(User.all)).to contain_exactly(ana)
    expect(described_class.new("all", default: tandon).users(User.where.not(tenant_id: nil))).to contain_exactly(ana, ben)
    expect(described_class.new(stern.id, default: tandon).campus_requests(User.all)).to contain_exactly(pat)
    expect(described_class.new(nil, default: tandon).campus_requests(User.all)).to be_empty
  end
end
