# Demo accounts for local development. Run with: bin/rails db:seed
return unless Rails.env.development?

host = Organization.find_or_create_by!(name: "Lakeside Rentals", kind: "host")
host.users.find_or_create_by!(email_address: "host@turntrack.test") do |user|
  user.name = "Hannah Host"
  user.role = "owner"
  user.password = "password123"
end

cleaning = Organization.find_or_create_by!(name: "Sparkle Cleaning Co.", kind: "cleaning")
cleaning.users.find_or_create_by!(email_address: "owner@turntrack.test") do |user|
  user.name = "Carla Owner"
  user.role = "owner"
  user.password = "password123"
end
cleaning.users.find_or_create_by!(email_address: "cleaner@turntrack.test") do |user|
  user.name = "Cody Cleaner"
  user.role = "cleaner"
  user.password = "password123"
end

# Three demo properties with bookings around today, loaded from a generated
# calendar instead of a real Airbnb link.
today = Date.current
[ [ "Lakeside Cottage", "emerald", cleaning ], [ "Pine Ridge Cabin", "sky", nil ], [ "Harbor View Loft", "violet", cleaning ] ].each_with_index do |(name, color, default_cleaner), i|
  property = host.properties.find_or_create_by!(name: name) do |p|
    p.color = color
    p.address = "#{10 + i} Main St"
    p.time_zone = host.time_zone
    p.default_cleaning_org = default_cleaner
  end
  feed = property.calendar_feeds.first || property.calendar_feeds.create!(url: "https://www.airbnb.com/calendar/ical/demo-#{i}.ics")
  stays = [ [ -2, 1 + i ], [ 1 + i, 4 + i ], [ 6 + i, 9 ], [ 9, 12 + i ] ]
  events = stays.each_with_index.map do |(arrive, leave), j|
    "BEGIN:VEVENT\nDTSTART;VALUE=DATE:#{(today + arrive).strftime('%Y%m%d')}\nDTEND;VALUE=DATE:#{(today + leave).strftime('%Y%m%d')}\nUID:demo-#{i}-#{j}\nSUMMARY:Reserved\nEND:VEVENT\n"
  end
  ics = "BEGIN:VCALENDAR\nVERSION:2.0\n#{events.join}END:VCALENDAR\n"
  CalendarSync.new(feed, fetcher: ->(_feed) { [ :ok, ics, {} ] }).call
end

puts "Seeded: host@turntrack.test, owner@turntrack.test, cleaner@turntrack.test (password: password123)"
