class AddUniqueActiveBookingIndex < ActiveRecord::Migration[8.1]
  def change
    add_index :bookings, :time_slot_id,
      unique: true,
      where: "status IN ('held', 'confirmed')",
      name: "index_bookings_one_active_per_slot"
  end
end
