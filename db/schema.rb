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

ActiveRecord::Schema[8.1].define(version: 2026_03_12_212726) do
  create_table "bookings", force: :cascade do |t|
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "held_at"
    t.string "status", default: "held", null: false
    t.integer "time_slot_id", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_bookings_on_email"
    t.index ["status"], name: "index_bookings_on_status"
    t.index ["time_slot_id"], name: "index_bookings_on_time_slot_id"
    t.index ["time_slot_id"], name: "index_bookings_one_active_per_slot", unique: true, where: "status IN ('held', 'confirmed')"
  end

  create_table "rooms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
  end

  create_table "time_slots", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "end_time"
    t.integer "room_id", null: false
    t.datetime "start_time"
    t.datetime "updated_at", null: false
    t.index ["room_id"], name: "index_time_slots_on_room_id"
  end

  add_foreign_key "bookings", "time_slots"
  add_foreign_key "time_slots", "rooms"
end
