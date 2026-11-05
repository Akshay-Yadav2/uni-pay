require "rails_helper"

RSpec.describe Tenant, type: :model do
  it "requires a name" do
    tenant = Tenant.new(name: "")
    expect(tenant).not_to be_valid
    expect(tenant.errors[:name]).to include("can't be blank")
  end

  it "requires a unique name, ignoring case" do
    Tenant.create!(name: "NYU Tandon")
    expect(Tenant.new(name: "nyu tandon")).not_to be_valid
  end

  it "has many users and events" do
    tenant = Tenant.create!(name: "NYU Tandon")
    user = User.create!(email: "ana@nyu.edu", password: "password123", tenant: tenant)
    event = Event.create!(title: "Robotics Night", credit_amount: 30, checkin_closes_at: 1.hour.from_now, tenant: tenant)

    expect(tenant.users).to contain_exactly(user)
    expect(tenant.events).to contain_exactly(event)
  end
end
