require "rails_helper"

RSpec.describe User, "#event_organizer?", type: :model do
  def user_with(role)
    User.new(email: "person@nyu.edu", password: "password123", role: role)
  end

  it "is true for organizers" do
    expect(user_with("organizer")).to be_event_organizer
  end

  it "is true for admins, who can do everything an organizer can" do
    expect(user_with("admin")).to be_event_organizer
  end

  it "is false for students and merchants" do
    expect(user_with("student")).not_to be_event_organizer
    expect(user_with("merchant")).not_to be_event_organizer
  end
end
