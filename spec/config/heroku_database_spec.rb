require "rails_helper"

# Heroku wipes files on every deploy and restart, so production data has to live in Heroku Postgres.
RSpec.describe "Heroku database setup" do
  let(:database_url) { "postgres://nyu_pay:secret@db.example.com:5432/nyu_pay" }

  def database_config
    previous_url = ENV["DATABASE_URL"]
    ENV["DATABASE_URL"] = database_url
    YAML.safe_load(ERB.new(Rails.root.join("config/database.yml").read).result, aliases: true)
  ensure
    ENV["DATABASE_URL"] = previous_url
  end

  it "keeps production's main database in Heroku Postgres from DATABASE_URL" do
    expect(database_config.dig("production", "primary")).to include("adapter" => "postgresql", "url" => database_url)
  end

  it "keeps development and tests on SQLite" do
    expect(database_config.dig("development", "adapter")).to eq("sqlite3")
    expect(database_config.dig("test", "adapter")).to eq("sqlite3")
  end

  it "installs the Postgres driver" do
    expect(Rails.root.join("Gemfile.lock").read).to match(/^    pg \(/)
  end

  it "starts Puma, migrates and seeds the database on every Heroku release" do
    procfile = Rails.root.join("Procfile")

    expect(procfile).to exist
    expect(procfile.read.lines.map(&:strip)).to include(
      "web: bundle exec puma -C config/puma.rb",
      "release: bundle exec rails db:migrate && bundle exec rails db:seed"
    )
  end
end
