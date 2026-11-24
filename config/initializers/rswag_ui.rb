# frozen_string_literal: true

Rswag::Ui.configure do |config|
  config.openapi_endpoint "/api-docs/v1/swagger.yaml", "PayDrop API v1"
  config.config_object[:docExpansion] = "list"
  config.config_object[:displayRequestDuration] = true
end
