class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :time_slot, null: false, foreign_key: true
      t.string :email, null: false
      t.string :status, null: false, default: "held"
      t.datetime :held_at
      t.datetime :confirmed_at

      t.timestamps
    end

    add_index :bookings, :status
    add_index :bookings, :email
  end
end
