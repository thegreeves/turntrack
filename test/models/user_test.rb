require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "a host account cannot have cleaners" do
    user = organizations(:lakeside).users.new(name: "Nope", email_address: "nope@example.com", password: "password123", role: :cleaner)
    assert_not user.valid?
    assert_includes user.errors[:role], "cleaner is only for cleaning businesses"
  end

  test "a cleaning business can have several cleaners" do
    sparkle = organizations(:sparkle)
    sparkle.users.create!(name: "Second Cleaner", email_address: "second@sparkle.example.com", password: "password123", role: :cleaner)
    assert_equal 2, sparkle.users.cleaner.count
  end

  test "passwords must be at least 8 characters" do
    user = organizations(:lakeside).users.new(name: "Short", email_address: "short@example.com", password: "short", role: :owner)
    assert_not user.valid?
  end
end
