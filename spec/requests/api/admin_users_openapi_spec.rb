# frozen_string_literal: true

require "openapi_helper"

RSpec.describe "Admin users API documentation", type: :request do
  let(:tandon) { Tenant.create!(name: "NYU Tandon") }
  let(:stern) { Tenant.create!(name: "NYU Stern") }
  let(:admin) do
    User.create!(name: "Campus Admin", email: "admin-users-api@nyu.edu", password: "password123", role: "admin", tenant: tandon)
  end
  let(:student) { User.create!(name: "Ana Lopez", email: "ana-users-api@nyu.edu", password: "password123", tenant: tandon) }
  let(:applicant) do
    User.create!(name: "Pat Pending", email: "pat-users-api@nyu.edu", password: "password123", requested_tenant: tandon)
  end
  let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: admin)}" }

  path "/api/v1/admin/users" do
    get "List users and pending campus requests, by campus" do
      tags "Admin"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins only. Starts on the admin's own campus; pass campus=<id> for another campus " \
                  "or campus=all for every campus."
      parameter name: :campus, in: :query, required: false, schema: { type: :string },
                description: "A campus id, or \"all\". Defaults to the admin's own campus."

      response "200", "users listed" do
        before do
          student
          applicant
          User.create!(name: "Sam Stern", email: "sam-users-api@nyu.edu", password: "password123", tenant: stern)
        end

        schema type: :object,
               required: %w[campus users pending_campus_requests],
               properties: {
                 campus: { type: :string, nullable: true, example: "NYU Tandon" },
                 users: { type: :array, items: { "$ref" => "#/components/schemas/AdminUser" } },
                 pending_campus_requests: { type: :array, items: { "$ref" => "#/components/schemas/AdminUser" } }
               }

        run_test! do
          body = response.parsed_body
          expect(body["users"].map { |user| user["email"] }).to contain_exactly(admin.email, student.email)
          expect(body["pending_campus_requests"].map { |user| user["email"] }).to eq([ applicant.email ])
          expect(body["pending_campus_requests"].first["requested_campus"]).to eq("NYU Tandon")
        end
      end

      response "401", "missing or invalid token" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "not an admin" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! do
          expect(AuditLog.where(event: "authorization.denied", user: student)).to exist
        end
      end
    end
  end

  path "/api/v1/admin/users/{id}" do
    parameter name: :id, in: :path, type: :integer, required: true

    patch "Change a user's role, plan or shop" do
      tags "Admin"
      consumes "application/json"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins only. Send any of role, tier and merchant_id; what you leave out stays as it is. " \
                  "Allowed roles are student, organizer, merchant and moderator; nobody can be made admin, and admins " \
                  "cannot be changed. VIP is only for students and organizers, and a person who becomes staff moves " \
                  "to the Free plan. merchant_id links a merchant to a shop on the admin's campus. Every change is audit-logged."
      parameter name: :body, in: :body, required: true, schema: {
        type: :object,
        required: %w[user],
        properties: {
          user: {
            type: :object,
            properties: {
              role: { type: :string, enum: %w[student organizer merchant moderator], example: "moderator" },
              tier: { type: :string, enum: User::TIERS, example: "vip" },
              merchant_id: { type: :integer, nullable: true, example: 3, description: "Shop a merchant works at" }
            }
          }
        }
      }

      let(:id) { student.id }
      let(:body) { { user: { role: "moderator" } } }

      response "200", "role changed" do
        schema type: :object, required: %w[user], properties: { user: { "$ref" => "#/components/schemas/AdminUser" } }

        run_test! do
          expect(student.reload.role).to eq("moderator")
          log = AuditLog.find_by!(event: "role.changed", record_id: student.id)
          expect(log.audited_changes).to eq("role" => %w[student moderator])
        end
      end

      response "422", "change not allowed, such as VIP for a staff account" do
        let(:body) { { user: { role: "moderator", tier: "vip" } } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(student.reload.role).to eq("student") }
      end

      response "400", "user missing" do
        let(:body) { { role: "moderator" } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "401", "missing or invalid token" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "not an admin" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(student.reload.role).to eq("student") }
      end

      response "404", "user does not exist" do
        let(:id) { 0 }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "422", "role is admin or not a known role" do
        let(:body) { { user: { role: "admin" } } }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(student.reload.role).to eq("student") }
      end
    end
  end

  path "/api/v1/admin/users/{id}/approve_campus" do
    parameter name: :id, in: :path, type: :integer, required: true

    post "Approve a pending campus request" do
      tags "Admin"
      produces "application/json"
      security [ { bearerAuth: [] }, { oauth2: [] } ]
      description "Admins only. Moves a user who asked to join the admin's campus onto it, " \
                  "records campus.approved in the audit log, and pays the student's one-time welcome credits."

      let(:id) { applicant.id }

      response "200", "campus approved" do
        schema type: :object, required: %w[user], properties: { user: { "$ref" => "#/components/schemas/AdminUser" } }

        run_test! do
          expect(applicant.reload.tenant).to eq(tandon)
          expect(applicant.requested_tenant).to be_nil
          expect(AuditLog.where(event: "campus.approved", record_id: applicant.id)).to exist
        end
      end

      response "401", "missing or invalid token" do
        let(:Authorization) { nil }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end

      response "403", "not an admin" do
        let(:Authorization) { "Bearer #{ApiAccessToken.issue(user: student)}" }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! { expect(applicant.reload.tenant).to be_nil }
      end

      response "404", "no pending request for this campus" do
        let(:id) { User.create!(email: "elsewhere-users-api@nyu.edu", password: "password123", requested_tenant: stern).id }

        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test!
      end
    end
  end

  it "refuses to change an admin's role" do
    other_admin = User.create!(email: "admin2-users-api@nyu.edu", password: "password123", role: "admin", tenant: tandon)

    patch "/api/v1/admin/users/#{other_admin.id}", params: { user: { role: "student" } },
                                                   headers: { "Authorization" => Authorization() }, as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(other_admin.reload.role).to eq("admin")
  end

  it "rejects a role that does not exist" do
    patch "/api/v1/admin/users/#{student.id}", params: { user: { role: "wizard" } },
                                               headers: { "Authorization" => Authorization() }, as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.dig("error", "code")).to eq("validation_failed")
  end
end
