class TimeSlot < ApplicationRecord
  belongs_to :room
  has_many :bookings

  validates :start_time, :end_time, presence: true
  validate :end_time_after_start_time
  validate :no_overlapping_slots

  scope :available, -> {
    left_joins(:bookings)
      .where(<<~SQL, Booking::HOLD_DURATION.ago)
        bookings.id IS NULL
        OR bookings.status IN ('released', 'expired')
        OR (bookings.status = 'held' AND bookings.held_at < ?)
      SQL
      .distinct
  }

  def active_booking
    bookings.where(status: %w[held confirmed]).order(created_at: :desc).first
  end

  def available?
    ab = active_booking
    ab.nil? || ab.expired?
  end

  private

  def end_time_after_start_time
    return if start_time.blank? || end_time.blank?

    if end_time <= start_time
      errors.add(:end_time, "must be after start time")
    end
  end

  def no_overlapping_slots
    return if start_time.blank? || end_time.blank? || room_id.blank?

    overlapping = TimeSlot.where(room_id: room_id)
      .where("start_time < ? AND end_time > ?", end_time, start_time)

    overlapping = overlapping.where.not(id: id) if persisted?

    if overlapping.exists?
      errors.add(:base, "overlaps with an existing time slot in this room")
    end
  end
end
