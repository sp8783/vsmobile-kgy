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

ActiveRecord::Schema[8.1].define(version: 2026_12_06_090000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "announcements", force: :cascade do |t|
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "expires_at"
    t.boolean "is_active", default: false, null: false
    t.datetime "published_at", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
  end

  create_table "discord_channels", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "label"
    t.string "purpose", null: false
    t.datetime "updated_at", null: false
    t.string "webhook_url"
    t.index ["purpose"], name: "index_discord_channels_on_purpose", unique: true
  end

  create_table "discord_notice_deliveries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "days_before", null: false
    t.bigint "event_id", null: false
    t.string "kind", null: false
    t.datetime "sent_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "kind", "days_before"], name: "index_discord_notice_deliveries_uniqueness", unique: true
    t.index ["event_id"], name: "index_discord_notice_deliveries_on_event_id"
  end

  create_table "discord_notices", force: :cascade do |t|
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.boolean "enabled", default: true, null: false
    t.string "kind", null: false
    t.jsonb "timings", default: [], null: false
    t.datetime "updated_at", null: false
    t.index ["kind"], name: "index_discord_notices_on_kind", unique: true
  end

  create_table "events", force: :cascade do |t|
    t.string "broadcast_url"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "discord_thread_url"
    t.integer "first_match_video_timestamp"
    t.date "held_on", null: false
    t.string "name", null: false
    t.datetime "stats_announced_at"
    t.datetime "timestamps_announced_at"
    t.datetime "updated_at", null: false
    t.index ["held_on"], name: "index_events_on_held_on"
  end

  create_table "favorite_matches", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "match_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["match_id"], name: "index_favorite_matches_on_match_id"
    t.index ["user_id", "match_id"], name: "index_favorite_matches_on_user_id_and_match_id", unique: true
    t.index ["user_id"], name: "index_favorite_matches_on_user_id"
  end

  create_table "master_emojis", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "image_key", null: false
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.integer "position"
    t.datetime "updated_at", null: false
  end

  create_table "match_players", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "damage_dealt"
    t.integer "damage_received"
    t.integer "deaths"
    t.boolean "ex_overlimit_activated"
    t.integer "exburst_count"
    t.integer "exburst_damage"
    t.integer "exburst_deaths"
    t.integer "first_unit_exburst_count"
    t.integer "kills"
    t.boolean "last_death_ex_available"
    t.bigint "match_id", null: false
    t.integer "match_rank"
    t.bigint "mobile_suit_id", null: false
    t.integer "position", null: false
    t.integer "score"
    t.jsonb "survival_times"
    t.boolean "survive_loss_ex_available"
    t.integer "team_number", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["match_id", "position"], name: "index_match_players_on_match_id_and_position", unique: true
    t.index ["match_id", "team_number"], name: "index_match_players_on_match_id_and_team_number"
    t.index ["match_id"], name: "index_match_players_on_match_id"
    t.index ["mobile_suit_id"], name: "index_match_players_on_mobile_suit_id"
    t.index ["team_number"], name: "index_match_players_on_team_number"
    t.index ["user_id", "mobile_suit_id"], name: "index_match_players_on_user_id_and_mobile_suit_id"
    t.index ["user_id"], name: "index_match_players_on_user_id"
  end

  create_table "match_stats_payloads", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "match_id", null: false
    t.jsonb "payload", null: false
    t.datetime "submitted_at"
    t.bigint "submitted_by_id"
    t.datetime "updated_at", null: false
    t.index ["match_id"], name: "index_match_stats_payloads_on_match_id", unique: true
    t.index ["submitted_by_id"], name: "index_match_stats_payloads_on_submitted_by_id"
  end

  create_table "match_timelines", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "game_end_cs"
    t.string "game_end_str"
    t.bigint "match_id", null: false
    t.jsonb "timeline_raw", null: false
    t.datetime "updated_at", null: false
    t.index ["match_id"], name: "index_match_timelines_on_match_id", unique: true
  end

  create_table "matches", force: :cascade do |t|
    t.integer "analysis_video_timestamp"
    t.datetime "created_at", null: false
    t.bigint "event_id", null: false
    t.datetime "game_started_at"
    t.datetime "played_at", null: false
    t.integer "reactions_count", default: 0, null: false
    t.bigint "rotation_match_id"
    t.boolean "team1_ex_overlimit_before_end"
    t.boolean "team2_ex_overlimit_before_end"
    t.datetime "updated_at", null: false
    t.integer "video_timestamp"
    t.integer "winning_team", null: false
    t.index ["event_id", "played_at"], name: "index_matches_on_event_id_and_played_at"
    t.index ["event_id"], name: "index_matches_on_event_id"
    t.index ["played_at"], name: "index_matches_on_played_at"
    t.index ["rotation_match_id"], name: "index_matches_on_rotation_match_id", unique: true
  end

  create_table "mobile_suits", force: :cascade do |t|
    t.string "bd_count"
    t.integer "cost", null: false
    t.datetime "created_at", null: false
    t.integer "durability"
    t.string "image_filename"
    t.string "name", null: false
    t.integer "position"
    t.string "red_lock_range"
    t.string "series", null: false
    t.datetime "updated_at", null: false
    t.integer "wiki_page_id"
    t.string "wiki_url"
    t.index ["cost"], name: "index_mobile_suits_on_cost"
    t.index ["name"], name: "index_mobile_suits_on_name"
    t.index ["wiki_page_id"], name: "index_mobile_suits_on_wiki_page_id", unique: true
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.string "auth_key", null: false
    t.datetime "created_at", null: false
    t.string "endpoint", null: false
    t.datetime "last_used_at"
    t.string "p256dh_key", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
    t.index ["last_used_at"], name: "index_push_subscriptions_on_last_used_at"
    t.index ["user_id"], name: "index_push_subscriptions_on_user_id"
  end

  create_table "reactions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "master_emoji_id", null: false
    t.bigint "match_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["master_emoji_id"], name: "index_reactions_on_master_emoji_id"
    t.index ["match_id"], name: "index_reactions_on_match_id"
    t.index ["user_id", "match_id", "master_emoji_id"], name: "index_reactions_unique", unique: true
    t.index ["user_id"], name: "index_reactions_on_user_id"
  end

  create_table "release_announcements", force: :cascade do |t|
    t.bigint "announcement_id"
    t.datetime "created_at", null: false
    t.datetime "discord_posted_at"
    t.datetime "updated_at", null: false
    t.string "version", null: false
    t.index ["announcement_id"], name: "index_release_announcements_on_announcement_id"
    t.index ["version"], name: "index_release_announcements_on_version", unique: true
  end

  create_table "rotation_matches", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "match_id"
    t.integer "match_index", null: false
    t.bigint "rotation_id", null: false
    t.boolean "skipped", default: false, null: false
    t.datetime "started_at"
    t.bigint "team1_player1_id", null: false
    t.bigint "team1_player2_id", null: false
    t.bigint "team2_player1_id", null: false
    t.bigint "team2_player2_id", null: false
    t.datetime "updated_at", null: false
    t.index ["match_id"], name: "index_rotation_matches_on_match_id", unique: true
    t.index ["rotation_id", "match_index"], name: "index_rotation_matches_on_rotation_id_and_match_index", unique: true
    t.index ["rotation_id"], name: "index_rotation_matches_on_rotation_id"
  end

  create_table "rotations", force: :cascade do |t|
    t.bigint "base_rotation_id"
    t.datetime "created_at", null: false
    t.integer "current_match_index", default: 0, null: false
    t.bigint "event_id", null: false
    t.boolean "is_active", default: false, null: false
    t.integer "round_number", default: 1, null: false
    t.datetime "updated_at", null: false
    t.index ["base_rotation_id"], name: "index_rotations_on_base_rotation_id"
    t.index ["event_id", "is_active"], name: "index_rotations_on_event_id_and_is_active"
    t.index ["event_id"], name: "index_rotations_on_event_id"
  end

  create_table "user_announcement_reads", force: :cascade do |t|
    t.bigint "announcement_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["announcement_id"], name: "index_user_announcement_reads_on_announcement_id"
    t.index ["user_id", "announcement_id"], name: "index_user_announcement_reads_on_user_id_and_announcement_id", unique: true
    t.index ["user_id"], name: "index_user_announcement_reads_on_user_id"
  end

  create_table "user_favorite_suits", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "mobile_suit_id", null: false
    t.integer "slot", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["mobile_suit_id"], name: "index_user_favorite_suits_on_mobile_suit_id"
    t.index ["user_id", "slot"], name: "index_user_favorite_suits_on_user_id_and_slot", unique: true
    t.index ["user_id"], name: "index_user_favorite_suits_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "encrypted_password", default: "", null: false
    t.boolean "is_admin", default: false, null: false
    t.boolean "is_guest", default: false, null: false
    t.string "nickname", null: false
    t.boolean "notification_enabled", default: false, null: false
    t.datetime "remember_created_at"
    t.datetime "updated_at", null: false
    t.string "username", default: "", null: false
    t.string "vsmobile_token"
    t.datetime "vsmobile_token_used_at"
    t.index ["username"], name: "index_users_on_username", unique: true
    t.index ["vsmobile_token"], name: "index_users_on_vsmobile_token", unique: true
  end

  create_table "vsmobile_parse_failures", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "event_id"
    t.bigint "match_ts"
    t.string "error_message", null: false
    t.jsonb "request_params", default: {}, null: false
    t.text "html", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_vsmobile_parse_failures_on_event_id"
    t.index ["user_id"], name: "index_vsmobile_parse_failures_on_user_id"
  end

  add_foreign_key "discord_notice_deliveries", "events", on_delete: :cascade
  add_foreign_key "favorite_matches", "matches"
  add_foreign_key "favorite_matches", "users"
  add_foreign_key "match_players", "matches"
  add_foreign_key "match_players", "mobile_suits"
  add_foreign_key "match_players", "users"
  add_foreign_key "match_stats_payloads", "matches", on_delete: :cascade
  add_foreign_key "match_stats_payloads", "users", column: "submitted_by_id", on_delete: :nullify
  add_foreign_key "match_timelines", "matches"
  add_foreign_key "matches", "events"
  add_foreign_key "matches", "rotation_matches"
  add_foreign_key "push_subscriptions", "users"
  add_foreign_key "reactions", "master_emojis"
  add_foreign_key "reactions", "matches"
  add_foreign_key "reactions", "users"
  add_foreign_key "release_announcements", "announcements", on_delete: :nullify
  add_foreign_key "rotation_matches", "matches"
  add_foreign_key "rotation_matches", "rotations"
  add_foreign_key "rotation_matches", "users", column: "team1_player1_id"
  add_foreign_key "rotation_matches", "users", column: "team1_player2_id"
  add_foreign_key "rotation_matches", "users", column: "team2_player1_id"
  add_foreign_key "rotation_matches", "users", column: "team2_player2_id"
  add_foreign_key "rotations", "events"
  add_foreign_key "rotations", "rotations", column: "base_rotation_id"
  add_foreign_key "user_announcement_reads", "announcements"
  add_foreign_key "user_announcement_reads", "users"
  add_foreign_key "user_favorite_suits", "mobile_suits"
  add_foreign_key "user_favorite_suits", "users"
  add_foreign_key "vsmobile_parse_failures", "events", on_delete: :nullify
  add_foreign_key "vsmobile_parse_failures", "users", on_delete: :nullify
end
