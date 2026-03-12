class TimeSlotsController < ApplicationController
  def index
    time_slots = TimeSlot.includes(:room).available.where("start_time > ?", Time.current)

    if params[:date].present?
      date = Date.parse(params[:date])
      time_slots = time_slots.where(start_time: date.beginning_of_day..date.end_of_day)
    end

    render json: time_slots.map { |ts|
      {
        id: ts.id,
        room: ts.room.name,
        start_time: ts.start_time,
        end_time: ts.end_time
      }
    }
  rescue Date::Error
    render json: { error: "Invalid date format. Use YYYY-MM-DD." }, status: :bad_request
  end

  def hold
    email = require_email
    return unless email

    booking = nil

    ActiveRecord::Base.transaction do
      time_slot = TimeSlot.lock.find(params[:id])

      if time_slot.start_time <= Time.current
        return render json: { error: "Cannot hold a time slot in the past" }, status: :unprocessable_entity
      end

      unless time_slot.available?
        return render json: { error: "This time slot is already held or booked" }, status: :conflict
      end

      # Expire any stale hold instead of destroying it
      active = time_slot.active_booking
      active.update!(status: "expired") if active&.expired?

      booking = time_slot.bookings.create!(
        email: email,
        status: "held",
        held_at: Time.current
      )
    end

    render json: booking_json(booking), status: :created
  end

  def confirm
    email = require_email
    return unless email

    ActiveRecord::Base.transaction do
      time_slot = TimeSlot.lock.find(params[:id])
      booking = time_slot.active_booking

      if booking.nil?
        return render json: { error: "No booking found for this time slot" }, status: :not_found
      end

      if booking.email != email.downcase.strip
        return render json: { error: "Email does not match the booking" }, status: :forbidden
      end

      booking.confirm!
      render json: booking_json(booking)
    end
  rescue ActiveRecord::RecordInvalid
    render json: { error: "Booking cannot be confirmed (it may have expired or been released)" }, status: :conflict
  end

  def release
    email = require_email
    return unless email

    ActiveRecord::Base.transaction do
      time_slot = TimeSlot.lock.find(params[:id])
      booking = time_slot.active_booking

      if booking.nil?
        return render json: { error: "No booking found for this time slot" }, status: :not_found
      end

      if booking.email != email.downcase.strip
        return render json: { error: "Email does not match the booking" }, status: :forbidden
      end

      booking.release!
      render json: booking_json(booking)
    end
  rescue ActiveRecord::RecordInvalid
    render json: { error: "Booking cannot be released (it may have already expired or been released)" }, status: :conflict
  end

  private

  def require_email
    email = params[:email]
    if email.blank?
      render json: { error: "Email is required" }, status: :unprocessable_entity
      return nil
    end
    email
  end

  def booking_json(booking)
    {
      id: booking.id,
      time_slot_id: booking.time_slot_id,
      email: booking.email,
      status: booking.status,
      held_at: booking.held_at,
      confirmed_at: booking.confirmed_at
    }
  end
end
