class BookingsController < ApplicationController
  def index
    email = params[:email]

    if email.blank?
      return render json: { error: "Email is required" }, status: :unprocessable_entity
    end

    bookings = Booking.includes(time_slot: :room)
      .where(email: email.downcase.strip)
      .where(status: %w[held confirmed])

    render json: bookings.filter_map { |b|
      # Skip lazily-expired holds
      next if b.expired?

      {
        id: b.id,
        time_slot_id: b.time_slot_id,
        room: b.time_slot.room.name,
        start_time: b.time_slot.start_time,
        end_time: b.time_slot.end_time,
        email: b.email,
        status: b.status,
        held_at: b.held_at,
        confirmed_at: b.confirmed_at
      }
    }
  end
end
