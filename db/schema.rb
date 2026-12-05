# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_05_000000) do
  create_table "audit_logs", force: :cascade do |t|
    t.integer "user_id"
    t.string "event", null: false
    t.string "ip_address"
    t.json "audited_changes", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "record_type"
    t.integer "record_id"
    t.index ["created_at"], name: "index_audit_logs_on_created_at"
    t.index ["event"], name: "index_audit_logs_on_event"
    t.index ["record_type", "record_id"], name: "index_audit_logs_on_record_type_and_record_id"
    t.index ["user_id"], name: "index_audit_logs_on_user_id"
  end

  create_table "courses", force: :cascade do |t|
    t.string "title"
    t.string "code"
    t.text "description"
    t.integer "credits"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "delivery_events", force: :cascade do |t|
    t.integer "receipt_id"
    t.string "provider_message_id", null: false
    t.string "event_type", null: false
    t.string "reason"
    t.datetime "occurred_at", null: false
    t.json "payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_message_id"], name: "index_delivery_events_on_provider_message_id"
    t.index ["receipt_id"], name: "index_delivery_events_on_receipt_id"
  end

  create_table "disputes", force: :cascade do |t|
    t.integer "transfer_id", null: false
    t.integer "opened_by_id", null: false
    t.integer "resolved_by_id"
    t.text "reason", null: false
    t.string "status", default: "open", null: false
    t.text "resolution_note"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["opened_by_id"], name: "index_disputes_on_opened_by_id"
    t.index ["resolved_by_id"], name: "index_disputes_on_resolved_by_id"
    t.index ["transfer_id"], name: "index_disputes_on_transfer_id"
    t.index ["transfer_id"], name: "index_disputes_one_open_per_transfer", unique: true, where: "status = 'open'"
  end

  create_table "enrollments", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "course_id", null: false
    t.string "grade"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_enrollments_on_course_id"
    t.index ["student_id"], name: "index_enrollments_on_student_id"
  end

  create_table "event_checkins", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "event_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_event_checkins_on_event_id"
    t.index ["user_id", "event_id"], name: "index_event_checkins_on_user_id_and_event_id", unique: true
    t.index ["user_id"], name: "index_event_checkins_on_user_id"
  end

  create_table "events", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.datetime "event_date"
    t.integer "credit_amount", default: 10, null: false
    t.string "checkin_token", null: false
    t.datetime "checkin_closes_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "tenant_id"
    t.index ["checkin_token"], name: "index_events_on_checkin_token", unique: true
    t.index ["tenant_id"], name: "index_events_on_tenant_id"
  end

  create_table "instructors", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "department"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_instructors_on_email", unique: true
  end

  create_table "ledger_entries", force: :cascade do |t|
    t.integer "wallet_id", null: false
    t.integer "amount", null: false
    t.string "description", null: false
    t.string "entry_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stripe_session_id"
    t.index ["stripe_session_id"], name: "index_ledger_entries_on_stripe_session_id", unique: true
    t.index ["wallet_id", "created_at"], name: "index_ledger_entries_on_wallet_id_and_created_at"
    t.index ["wallet_id"], name: "index_ledger_entries_on_wallet_id"
  end

  create_table "marketplace_items", force: :cascade do |t|
    t.integer "tenant_id", null: false
    t.string "name", null: false
    t.integer "credit_cost", null: false
    t.string "required_tier"
    t.boolean "listed", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id"], name: "index_marketplace_items_on_tenant_id"
  end

  create_table "marketplace_redemptions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "marketplace_item_id", null: false
    t.integer "credits_spent", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["marketplace_item_id"], name: "index_marketplace_redemptions_on_marketplace_item_id"
    t.index ["user_id", "marketplace_item_id"], name: "index_unique_marketplace_redemptions_per_user_item", unique: true
    t.index ["user_id"], name: "index_marketplace_redemptions_on_user_id"
    t.check_constraint "credits_spent > 0", name: "credits_spent_must_be_positive"
  end

  create_table "merchants", force: :cascade do |t|
    t.integer "tenant_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_merchants_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_merchants_on_tenant_id"
  end

  create_table "paydrop_presences", force: :cascade do |t|
    t.integer "user_id", null: false
    t.decimal "latitude", precision: 9, scale: 6, null: false
    t.decimal "longitude", precision: 9, scale: 6, null: false
    t.datetime "last_seen_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["last_seen_at"], name: "index_paydrop_presences_on_last_seen_at"
    t.index ["user_id"], name: "index_paydrop_presences_on_user_id", unique: true
  end

  create_table "paydrop_requests", force: :cascade do |t|
    t.integer "sender_id", null: false
    t.integer "recipient_id", null: false
    t.integer "transfer_id"
    t.integer "amount", null: false
    t.string "code", null: false
    t.integer "attempts", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["recipient_id", "status"], name: "index_paydrop_requests_on_recipient_id_and_status"
    t.index ["recipient_id"], name: "index_paydrop_requests_on_recipient_id"
    t.index ["sender_id"], name: "index_paydrop_requests_on_sender_id"
    t.index ["transfer_id"], name: "index_paydrop_requests_on_transfer_id"
  end

  create_table "phone_verifications", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "phone_number", null: false
    t.string "code_digest"
    t.boolean "checked_by_provider", default: false, null: false
    t.string "provider_sid"
    t.integer "attempts", default: 0, null: false
    t.datetime "expires_at", null: false
    t.datetime "verified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "created_at"], name: "index_phone_verifications_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_phone_verifications_on_user_id"
  end

  create_table "receipts", force: :cascade do |t|
    t.integer "transaction_id", null: false
    t.string "recipient_email", null: false
    t.string "status", default: "pending", null: false
    t.string "provider_message_id"
    t.text "error_message"
    t.datetime "sent_at"
    t.integer "resend_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "delivery_status", default: "unknown", null: false
    t.datetime "delivery_status_at"
    t.index ["transaction_id", "status"], name: "index_receipts_on_transaction_id_and_status"
    t.index ["transaction_id"], name: "index_receipts_on_transaction_id"
  end

  create_table "redemption_tokens", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "merchant_id"
    t.string "code", null: false
    t.integer "amount", null: false
    t.string "status", default: "unused", null: false
    t.datetime "redeemed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_redemption_tokens_on_code", unique: true
    t.index ["merchant_id"], name: "index_redemption_tokens_on_merchant_id"
    t.index ["user_id"], name: "index_redemption_tokens_on_user_id"
  end

  create_table "sms_verifications", force: :cascade do |t|
    t.integer "transfer_id", null: false
    t.string "code_digest"
    t.string "phone_last_four", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "expires_at", null: false
    t.datetime "verified_at"
    t.string "provider_sid"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "checked_by_provider", default: false, null: false
    t.index ["expires_at"], name: "index_sms_verifications_on_expires_at"
    t.index ["transfer_id"], name: "index_sms_verifications_on_transfer_id"
  end

  create_table "students", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.integer "age"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "suppressed_emails", force: :cascade do |t|
    t.string "address", null: false
    t.string "reason"
    t.datetime "suppressed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["address"], name: "index_suppressed_emails_on_address", unique: true
  end

  create_table "system_parameters", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_system_parameters_on_key", unique: true
  end

  create_table "tenants", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "sms_verification_threshold"
    t.string "time_zone", default: "UTC", null: false
    t.index ["name"], name: "index_tenants_on_name", unique: true
  end

  create_table "transactions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "merchant_id", null: false
    t.string "kind", null: false
    t.integer "amount", null: false
    t.string "status", default: "pending", null: false
    t.string "reference", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merchant_id"], name: "index_transactions_on_merchant_id"
    t.index ["reference"], name: "index_transactions_on_reference", unique: true
    t.index ["user_id"], name: "index_transactions_on_user_id"
  end

  create_table "transfers", force: :cascade do |t|
    t.integer "sender_id", null: false
    t.integer "recipient_id", null: false
    t.integer "amount", null: false
    t.string "status", default: "pending_verification", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "channel", default: "standard", null: false
    t.integer "fee", default: 0, null: false
    t.string "reference"
    t.index ["recipient_id"], name: "index_transfers_on_recipient_id"
    t.index ["reference"], name: "index_transfers_on_reference", unique: true
    t.index ["sender_id"], name: "index_transfers_on_sender_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "role", default: "student", null: false
    t.string "tier", default: "free", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "tenant_id"
    t.string "phone_number"
    t.datetime "phone_verified_at"
    t.datetime "email_confirmed_at"
    t.integer "merchant_id"
    t.integer "api_token_version", default: 0, null: false
    t.integer "requested_tenant_id"
    t.datetime "deleted_at"
    t.index ["deleted_at"], name: "index_users_on_deleted_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["merchant_id"], name: "index_users_on_merchant_id"
    t.index ["requested_tenant_id"], name: "index_users_on_requested_tenant_id"
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  create_table "wallets", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "balance", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_wallets_on_user_id", unique: true
  end

  add_foreign_key "audit_logs", "users"
  add_foreign_key "delivery_events", "receipts"
  add_foreign_key "disputes", "transfers"
  add_foreign_key "disputes", "users", column: "opened_by_id"
  add_foreign_key "disputes", "users", column: "resolved_by_id"
  add_foreign_key "enrollments", "courses"
  add_foreign_key "enrollments", "students"
  add_foreign_key "event_checkins", "events"
  add_foreign_key "event_checkins", "users"
  add_foreign_key "events", "tenants"
  add_foreign_key "ledger_entries", "wallets"
  add_foreign_key "marketplace_items", "tenants"
  add_foreign_key "marketplace_redemptions", "marketplace_items"
  add_foreign_key "marketplace_redemptions", "users"
  add_foreign_key "merchants", "tenants"
  add_foreign_key "paydrop_presences", "users"
  add_foreign_key "paydrop_requests", "transfers"
  add_foreign_key "paydrop_requests", "users", column: "recipient_id"
  add_foreign_key "paydrop_requests", "users", column: "sender_id"
  add_foreign_key "phone_verifications", "users"
  add_foreign_key "receipts", "transactions"
  add_foreign_key "redemption_tokens", "merchants"
  add_foreign_key "redemption_tokens", "users"
  add_foreign_key "sms_verifications", "transfers"
  add_foreign_key "transactions", "merchants"
  add_foreign_key "transactions", "users"
  add_foreign_key "transfers", "users", column: "recipient_id"
  add_foreign_key "transfers", "users", column: "sender_id"
  add_foreign_key "users", "merchants"
  add_foreign_key "users", "tenants"
  add_foreign_key "users", "tenants", column: "requested_tenant_id"
end
