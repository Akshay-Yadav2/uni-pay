# frozen_string_literal: true

require "rails_helper"

# Guards the generated OpenAPI document (swagger/v1/swagger.yaml) so the API docs
# stay complete: every API route is documented, and every operation explains
# itself, its auth failures and the tags it uses.
RSpec.describe "OpenAPI contract" do
  let(:document) { YAML.load_file(Rails.root.join("swagger/v1/swagger.yaml")) }
  let(:operations) do
    document.fetch("paths").flat_map do |path, item|
      item.except("parameters").map { |verb, operation| [ verb.upcase, path, operation ] }
    end
  end
  let(:secured_operations) { operations.select { |_, _, operation| operation["security"].present? } }
  let(:oauth_token_path) { "/api/v1/oauth/token" }

  it "documents every API route" do
    api_routes = Rails.application.routes.routes.filter_map do |route|
      path = route.path.spec.to_s.delete_suffix("(.:format)")
      next unless path.start_with?("/api/v1/")

      # Rails adds PUT next to every PATCH; the PATCH form is the documented one.
      next if route.verb == "PUT"

      "#{route.verb} #{path.gsub(/:(\w+)/, '{\1}')}"
    end.uniq

    documented = operations.map { |verb, path, _| "#{verb} #{path}" }

    expect(api_routes - documented).to be_empty
  end

  it "declares every tag it uses, with a description" do
    declared = document.fetch("tags").to_h { |tag| [ tag["name"], tag["description"] ] }
    used = operations.flat_map { |_, _, operation| operation.fetch("tags", []) }.uniq

    expect(used - declared.keys).to be_empty
    expect(declared.select { |_, description| description.blank? }.keys).to be_empty
  end

  it "gives every operation a summary, a description and a tag" do
    incomplete = operations.reject do |_, _, operation|
      operation["summary"].present? && operation["description"].present? && operation["tags"].present?
    end

    expect(incomplete.map { |verb, path, _| "#{verb} #{path}" }).to be_empty
  end

  it "documents the 401 response for every operation that needs a token" do
    missing = secured_operations.reject { |_, _, operation| operation.fetch("responses").key?("401") }

    expect(missing.map { |verb, path, _| "#{verb} #{path}" }).to be_empty
  end

  it "describes error responses with the shared ErrorResponse schema" do
    loose = operations.flat_map do |verb, path, operation|
      # The OAuth token endpoint answers in the RFC 6749 error shape instead.
      expected = path == oauth_token_path ? "OAuthError" : "ErrorResponse"

      operation.fetch("responses").filter_map do |code, response|
        next unless code.to_i >= 400

        schema = response.dig("content", "application/json", "schema")
        "#{verb} #{path} #{code}" unless schema == { "$ref" => "#/components/schemas/#{expected}" }
      end
    end

    expect(loose).to be_empty
  end

  it "lets every signed-in operation take a Bearer token or an OAuth login" do
    single = secured_operations.reject do |_, _, operation|
      operation["security"].flat_map(&:keys).sort == %w[bearerAuth oauth2]
    end

    expect(single.map { |verb, path, _| "#{verb} #{path}" }).to be_empty
  end

  it "points the OAuth password flow at the documented token endpoint" do
    flow = document.dig("components", "securitySchemes", "oauth2", "flows", "password")

    expect(flow["tokenUrl"]).to eq(oauth_token_path)
    expect(document.dig("paths", oauth_token_path, "post")).to be_present
  end

  it "only references schemas that exist" do
    refs = document.to_s.scan(%r{#/components/schemas/(\w+)}).flatten.uniq

    expect(refs - document.dig("components", "schemas").keys).to be_empty
  end

  it "lets Try it out call whichever host serves the docs" do
    urls = document.fetch("servers").map { |server| server["url"] }

    expect(urls.first).to eq("/")
    expect(urls).to include("http://localhost:3000")
  end
end
