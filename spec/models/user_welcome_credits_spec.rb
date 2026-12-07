require "rails_helper"
require Rails.root.join("spec/support/welcome_credits_helper")

RSpec.describe User, "#claim_welcome_credits!" do
  include WelcomeCreditsHelper

  around { |example| with_welcome_credits { example.run } }

  let(:tenant) { Tenant.create!(name: "NYU Tandon") }
  let(:student) { User.create!(name: "Ana Lopez", email: "al1234@nyu.edu", password: "password123", tenant: tenant) }

  it "gives a new student 100 credits, creating their wallet if needed" do
    expect(student.wallet).to be_nil

    student.claim_welcome_credits!

    expect(student.reload.wallet.balance).to eq(100)
  end

  it "records the credits as a welcome bonus in the wallet history" do
    student.claim_welcome_credits!

    entry = student.wallet.ledger_entries.sole
    expect(entry).to have_attributes(amount: 100, entry_type: "welcome_bonus", description: "Welcome bonus")
  end

  it "adds to whatever is already in the wallet" do
    student.create_wallet!(balance: 40)

    student.claim_welcome_credits!

    expect(student.wallet.reload.balance).to eq(140)
  end

  it "only ever pays the bonus once" do
    student.claim_welcome_credits!

    expect { student.claim_welcome_credits! }.not_to change { student.wallet.reload.balance }
    expect(student.wallet.ledger_entries.where(entry_type: "welcome_bonus").count).to eq(1)
  end

  it "audit-logs the bonus" do
    student.claim_welcome_credits!

    expect(AuditLog.find_by!(event: "wallet.welcome_bonus", user: student).audited_changes).to eq("credits" => 100)
  end

  it "pays nothing while the student's campus request is pending" do
    pending_student = User.create!(name: "Pat Pending", email: "pp1234@nyu.edu", password: "password123",
                                   requested_tenant: tenant)

    pending_student.claim_welcome_credits!

    expect(pending_student.reload.wallet).to be_nil
  end

  it "pays nothing when the bonus is turned off" do
    with_welcome_credits(0) { student.claim_welcome_credits! }

    expect(student.reload.wallet).to be_nil
  end

  it "pays whatever amount is configured" do
    with_welcome_credits(250) { student.claim_welcome_credits! }

    expect(student.wallet.balance).to eq(250)
  end

  it "counts the bonus as received credits in the history filter" do
    student.claim_welcome_credits!

    expect(student.wallet.ledger_entries.of_type("received").count).to eq(1)
  end
end
