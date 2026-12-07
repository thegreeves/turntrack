require "test_helper"

class RegistrationTest < ActiveSupport::TestCase
  def valid_attributes(overrides = {})
    { kind: "host", name: "Grace Host", organization_name: "Grace Rentals",
      email_address: "grace@example.com", password: "password123" }.merge(overrides)
  end

  test "creates a host organization and its owner" do
    registration = Registration.new(valid_attributes)
    assert_difference [ "Organization.count", "User.count" ], 1 do
      assert registration.save
    end
    assert registration.user.owner?
    assert registration.user.organization.host?
  end

  test "creates a cleaning business" do
    registration = Registration.new(valid_attributes(kind: "cleaning", email_address: "clean@example.com"))
    assert registration.save
    assert registration.user.organization.cleaning?
  end

  test "rolls back the organization when the user is invalid" do
    registration = Registration.new(valid_attributes(email_address: "host@example.com"))
    assert_no_difference "Organization.count" do
      assert_not registration.save
    end
    assert registration.errors[:email_address].any?
  end

  test "rejects an unknown kind" do
    assert_not Registration.new(valid_attributes(kind: "admin")).valid?
  end
end
