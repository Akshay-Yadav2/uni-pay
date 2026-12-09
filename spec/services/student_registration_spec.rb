require "rails_helper"

RSpec.describe StudentRegistration do
  include ActiveJob::TestHelper

  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:attributes) do
    { name: "New Student", email: "new.student@nyu.edu", password: "password123",
      password_confirmation: "password123", tenant_id: tenant.id }
  end

  it "emails a new student a link to confirm their address" do
    registration = described_class.new(attributes)

    expect { registration.save }.to have_enqueued_job(DeliverEmailConfirmationJob).with(kind_of(Integer))
  end

  it "thanks a new student for creating an account" do
    registration = described_class.new(attributes)

    expect { registration.save }.to have_enqueued_job(DeliverWelcomeEmailJob).with(kind_of(Integer))
  end

  it "sends nothing when signup fails" do
    registration = described_class.new(attributes.merge(email: "not-nyu@gmail.com"))

    expect { registration.save }.not_to have_enqueued_job(DeliverEmailConfirmationJob)
    expect { registration.save }.not_to have_enqueued_job(DeliverWelcomeEmailJob)
  end
end
