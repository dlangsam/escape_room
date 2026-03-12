class Booking < ApplicationRecord
  HOLD_DURATION = 5.minutes

  belongs_to :time_slot

  validates :email, presence: true
  validates :status, inclusion: { in: %w[held confirmed released expired] }

  before_validation :normalize_email

  scope :active, -> { where(status: %w[held confirmed]) }

  def held?
    status == "held"
  end

  def confirmed?
    status == "confirmed"
  end

  def released?
    status == "released"
  end

  def expired?
    return true if status == "expired"

    held? && held_at < HOLD_DURATION.ago
  end

  def confirm!
    check_expiration!
    raise ActiveRecord::RecordInvalid, self unless held?

    update!(status: "confirmed", confirmed_at: Time.current)
  end

  def release!
    check_expiration!
    raise ActiveRecord::RecordInvalid, self unless held?

    update!(status: "released")
  end

  private

  def normalize_email
    self.email = email&.downcase&.strip
  end

  def check_expiration!
    if held? && held_at < HOLD_DURATION.ago
      update!(status: "expired")
    end
  end
end
