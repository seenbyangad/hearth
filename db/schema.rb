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

ActiveRecord::Schema[8.1].define(version: 2026_12_10_153335) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_db_files", force: :cascade do |t|
    t.string "ref", null: false
    t.binary "data", null: false
    t.datetime "created_at", null: false
    t.index ["ref"], name: "index_active_storage_db_files_on_ref", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "book_pages", force: :cascade do |t|
    t.bigint "book_id", null: false
    t.integer "position", null: false
    t.text "text", null: false
    t.text "picture_description"
    t.boolean "drawing_failed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id"], name: "index_book_pages_on_book_id"
  end

  create_table "books", force: :cascade do |t|
    t.bigint "kid_id", null: false
    t.bigint "mentor_id", null: false
    t.string "title"
    t.string "status", default: "writing", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kid_id"], name: "index_books_on_kid_id"
    t.index ["mentor_id"], name: "index_books_on_mentor_id"
  end

  create_table "chats", force: :cascade do |t|
    t.string "title"
    t.bigint "mentor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "kid_id", null: false
    t.index ["kid_id", "mentor_id"], name: "index_chats_on_kid_id_and_mentor_id", unique: true
    t.index ["kid_id"], name: "index_chats_on_kid_id"
    t.index ["mentor_id"], name: "index_chats_on_mentor_id"
  end

  create_table "daily_summaries", force: :cascade do |t|
    t.bigint "kid_id", null: false
    t.date "day", null: false
    t.text "text"
    t.integer "messages_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kid_id", "day"], name: "index_daily_summaries_on_kid_id_and_day", unique: true
    t.index ["kid_id"], name: "index_daily_summaries_on_kid_id"
  end

  create_table "kids", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.integer "age", null: false
    t.string "avatar", null: false
    t.integer "daily_minutes", default: 30, null: false
    t.boolean "voice_on", default: true, null: false
    t.jsonb "hidden_mentor_ids", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "live_calls_on", default: false, null: false
    t.index ["user_id"], name: "index_kids_on_user_id"
  end

  create_table "memories", force: :cascade do |t|
    t.string "content"
    t.bigint "mentor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "kid_id", null: false
    t.index ["kid_id"], name: "index_memories_on_kid_id"
    t.index ["mentor_id"], name: "index_memories_on_mentor_id"
  end

  create_table "mentors", force: :cascade do |t|
    t.string "name"
    t.string "specialty"
    t.string "tagline"
    t.text "system_prompt"
    t.string "avatar"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.text "personality"
    t.text "appearance"
    t.string "photo_status"
    t.text "greeting"
    t.jsonb "starters", default: [], null: false
    t.bigint "kid_id"
    t.datetime "approved_at"
    t.string "voice"
    t.text "voice_style"
    t.index ["kid_id"], name: "index_mentors_on_kid_id"
    t.index ["user_id"], name: "index_mentors_on_user_id"
  end

  create_table "messages", force: :cascade do |t|
    t.string "role"
    t.text "content"
    t.bigint "chat_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "quick_replies", default: [], null: false
    t.string "safety"
    t.boolean "offers_book", default: false, null: false
    t.index ["chat_id"], name: "index_messages_on_chat_id"
  end

  create_table "safety_alerts", force: :cascade do |t|
    t.bigint "kid_id", null: false
    t.bigint "chat_id", null: false
    t.bigint "message_id"
    t.string "level", null: false
    t.string "source", null: false
    t.text "note"
    t.datetime "seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_id"], name: "index_safety_alerts_on_chat_id"
    t.index ["kid_id"], name: "index_safety_alerts_on_kid_id"
    t.index ["message_id"], name: "index_safety_alerts_on_message_id"
  end

  create_table "screen_times", force: :cascade do |t|
    t.bigint "kid_id", null: false
    t.date "day", null: false
    t.integer "seconds", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kid_id", "day"], name: "index_screen_times_on_kid_id_and_day", unique: true
    t.index ["kid_id"], name: "index_screen_times_on_kid_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "bedtime_from"
    t.string "bedtime_to"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "book_pages", "books"
  add_foreign_key "books", "kids"
  add_foreign_key "books", "mentors"
  add_foreign_key "chats", "kids"
  add_foreign_key "chats", "mentors"
  add_foreign_key "daily_summaries", "kids"
  add_foreign_key "kids", "users"
  add_foreign_key "memories", "kids"
  add_foreign_key "memories", "mentors"
  add_foreign_key "mentors", "kids"
  add_foreign_key "mentors", "users"
  add_foreign_key "messages", "chats"
  add_foreign_key "safety_alerts", "chats"
  add_foreign_key "safety_alerts", "kids"
  add_foreign_key "safety_alerts", "messages"
  add_foreign_key "screen_times", "kids"
end
