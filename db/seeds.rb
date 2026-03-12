rooms = [
  Room.find_or_create_by!(name: "The Haunted Mansion"),
  Room.find_or_create_by!(name: "Prison Break"),
  Room.find_or_create_by!(name: "The Mad Scientist's Lab")
]

# Create slots for the next 7 days, 10am-8pm, 1-hour slots
base_date = Date.tomorrow

rooms.each do |room|
  7.times do |day_offset|
    date = base_date + day_offset.days
    (10..19).each do |hour|
      start_time = date.in_time_zone.change(hour: hour)
      end_time = start_time + 1.hour

      TimeSlot.find_or_create_by!(
        room: room,
        start_time: start_time,
        end_time: end_time
      )
    end
  end
end

puts "Seeded #{Room.count} rooms and #{TimeSlot.count} time slots."
