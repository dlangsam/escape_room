class Room < ApplicationRecord
  has_many :time_slots, dependent: :destroy

  validates :name, presence: true
end
