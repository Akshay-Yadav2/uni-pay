require "rails_helper"

RSpec.describe ApiAccessToken do
  let(:user) do
    User.create!(name: "Test Student", email: "student@nyu.edu", password: "Password123!")
  end

  it "verifies a signed token and returns its user" do
    token = described_class.issue(user: user)

    expect(described_class.user(token)).to eq(user)
  end

  it "rejects an expired token" do
    token = described_class.issue(user: user)

    travel 2.hours do
      expect { described_class.user(token) }.to raise_error(ApiAccessToken::InvalidToken)
    end
  end

  it "rejects a token signed with another key" do
    forged = JWT.encode({ sub: user.id.to_s, exp: 1.hour.from_now.to_i,
                          iss: "nyu-pay", aud: "nyu-pay-api" }, "wrong-key", "HS256")

    expect { described_class.user(forged) }.to raise_error(ApiAccessToken::InvalidToken)
  end

  it "rejects a token intended for another audience" do
    token = described_class.issue(user: user)
    payload, = JWT.decode(token, nil, false)
    payload["aud"] = "another-api"
    wrong_audience = JWT.encode(payload, Rails.application.key_generator.generate_key("nyu-pay-api-jwt-v1", 32), "HS256")

    expect { described_class.user(wrong_audience) }.to raise_error(ApiAccessToken::InvalidToken)
  end

  it "rejects a token issued in the future" do
    token = travel_to(2.hours.from_now) { described_class.issue(user: user) }

    expect { described_class.user(token) }.to raise_error(ApiAccessToken::InvalidToken)
  end

  it "rejects a missing token" do
    expect { described_class.user("") }.to raise_error(ApiAccessToken::InvalidToken)
  end

  it "rejects a token after the user logs out" do
    token = described_class.issue(user: user)
    user.increment!(:api_token_version)

    expect { described_class.user(token) }.to raise_error(ApiAccessToken::InvalidToken)
  end
end
