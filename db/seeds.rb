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

puts "Seeded: host@turntrack.test, owner@turntrack.test, cleaner@turntrack.test (password: password123)"
