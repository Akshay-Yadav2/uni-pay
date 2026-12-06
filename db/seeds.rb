# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

[ "NYU Tandon", "NYU CAS", "NYU Stern", "NYU Abu Dhabi" ].each do |campus_name|
  Tenant.find_or_create_by!(name: campus_name)
end

# Demo accounts, credits and sample data for development and the class demo.
# Production leaves them out unless SEED_DEMO_DATA=true (set on Heroku for the class demo).
load Rails.root.join("db/seeds/demo.rb") if !Rails.env.production? || ENV["SEED_DEMO_DATA"] == "true"
