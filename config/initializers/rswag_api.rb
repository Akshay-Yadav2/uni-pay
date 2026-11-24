# frozen_string_literal: true

Rswag::Api.configure do |config|
  # Keep this path aligned with spec/openapi_helper.rb. The API engine serves
  # the generated document at /api-docs/v1/swagger.yaml.
  config.openapi_root = Rails.root.join("swagger").to_s
end
