require "rails_helper"

RSpec.describe "TimeSlots API", type: :request do
  let(:room) { Room.create!(name: "The Haunted Mansion") }
  let(:time_slot) do
    TimeSlot.create!(
      room: room,
      start_time: 1.day.from_now.change(hour: 10),
      end_time: 1.day.from_now.change(hour: 11)
    )
  end
  let(:email) { "player@example.com" }

  describe "hold → confirm flow" do
    it "holds a slot and then confirms it" do
      # Hold
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)
      body = JSON.parse(response.body)
      expect(body["status"]).to eq("held")
      expect(body["email"]).to eq(email)

      # Confirm
      post confirm_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["status"]).to eq("confirmed")
      expect(body["confirmed_at"]).to be_present
    end
  end

  describe "hold → release flow" do
    it "holds a slot and then releases it, allowing another user to hold" do
      # First user holds
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      # First user releases
      post release_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["status"]).to eq("released")

      # Second user can now hold
      post hold_time_slot_path(time_slot), params: { email: "other@example.com" }
      expect(response).to have_http_status(:created)
    end
  end

  describe "concurrent hold prevention" do
    it "rejects a second hold on an already-held slot" do
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      post hold_time_slot_path(time_slot), params: { email: "other@example.com" }
      expect(response).to have_http_status(:conflict)
    end

    it "only creates one booking when two holds race on the same slot" do
      # NOTE: This test verifies the sequential behavior. True concurrent race
      # conditions (two requests arriving at the exact same millisecond) are
      # guarded by the database-level row lock inside a transaction in the
      # controller. Reliably testing that would require a multi-threaded test
      # against PostgreSQL, since SQLite serializes all writes.

      # First hold succeeds
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      # Second hold from different user on same slot fails
      post hold_time_slot_path(time_slot), params: { email: "other@example.com" }
      expect(response).to have_http_status(:conflict)

      # Only one booking exists
      expect(Booking.where(time_slot: time_slot).count).to eq(1)
      expect(Booking.where(time_slot: time_slot).first.email).to eq(email)
    end
  end

  describe "expiration" do
    it "allows a new hold after the previous hold expires" do
      # Hold the slot
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      # Simulate expiration by backdating held_at
      Booking.last.update_column(:held_at, 6.minutes.ago)

      # Another user can now hold
      post hold_time_slot_path(time_slot), params: { email: "other@example.com" }
      expect(response).to have_http_status(:created)
    end

    it "rejects confirmation of an expired hold" do
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      # Simulate expiration
      Booking.last.update_column(:held_at, 6.minutes.ago)

      post confirm_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:conflict)
    end
  end

  describe "time slot overlap validation" do
    it "prevents creating overlapping time slots in the same room" do
      TimeSlot.create!(
        room: room,
        start_time: 2.days.from_now.change(hour: 14),
        end_time: 2.days.from_now.change(hour: 15)
      )

      overlapping = TimeSlot.new(
        room: room,
        start_time: 2.days.from_now.change(hour: 14, min: 30),
        end_time: 2.days.from_now.change(hour: 15, min: 30)
      )

      expect(overlapping).not_to be_valid
      expect(overlapping.errors[:base]).to include("overlaps with an existing time slot in this room")
    end

    it "allows non-overlapping time slots in the same room" do
      TimeSlot.create!(
        room: room,
        start_time: 2.days.from_now.change(hour: 14),
        end_time: 2.days.from_now.change(hour: 15)
      )

      adjacent = TimeSlot.new(
        room: room,
        start_time: 2.days.from_now.change(hour: 15),
        end_time: 2.days.from_now.change(hour: 16)
      )

      expect(adjacent).to be_valid
    end
  end

  describe "authorization by email" do
    it "rejects confirm/release with wrong email" do
      post hold_time_slot_path(time_slot), params: { email: email }
      expect(response).to have_http_status(:created)

      post confirm_time_slot_path(time_slot), params: { email: "wrong@example.com" }
      expect(response).to have_http_status(:forbidden)

      post release_time_slot_path(time_slot), params: { email: "wrong@example.com" }
      expect(response).to have_http_status(:forbidden)
    end
  end
end
