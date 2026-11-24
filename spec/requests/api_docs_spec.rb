# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API documentation", type: :request do
  it "serves the Swagger UI page" do
    get "/api-docs"
    follow_redirect! if response.redirect?

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("swagger-ui")
  end

  it "serves the generated OpenAPI document" do
    get "/api-docs/v1/swagger.yaml"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/yaml")
    expect(response.body).to include("openapi: 3.0.1", "/api/v1/session")
  end
end
