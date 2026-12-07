require "test_helper"

class PropertiesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @property = properties(:cottage)
    @ics = file_fixture("airbnb.ics").read
  end

  def stub_fetch(body = @ics, &block)
    CalendarSync.stub_any_instance_fetch([ :ok, body, {} ], &block)
  end

  test "hosts see their properties" do
    sign_in_as users(:host_owner)
    get properties_path
    assert_response :success
    assert_select "h2", "Lakeside Cottage"
  end

  test "cleaners cannot see the properties list" do
    sign_in_as users(:cleaner)
    get properties_path
    assert_redirected_to dashboard_path
  end

  test "adding a property with a calendar link syncs it right away" do
    sign_in_as users(:host_owner)
    stub_fetch do
      post properties_path, params: { property: { name: "Beach House", time_zone: "Eastern Time (US & Canada)",
        checkout_time: "10:00", checkin_time: "16:00", color: "sky",
        calendar_url: "https://www.airbnb.com/calendar/ical/999.ics?s=x" } }
    end
    property = Property.find_by!(name: "Beach House")
    assert_redirected_to property
    assert_equal 1, property.calendar_feeds.count
    assert_equal 3, property.turnovers.count
    follow_redirect!
    assert_select "#notice", /Calendar synced/
  end

  test "adding a property without a calendar link" do
    sign_in_as users(:host_owner)
    post properties_path, params: { property: { name: "Cabin", time_zone: "Eastern Time (US & Canada)", color: "rose" } }
    assert_redirected_to Property.find_by!(name: "Cabin")
  end

  test "invalid property re-renders the form" do
    sign_in_as users(:host_owner)
    post properties_path, params: { property: { name: "" } }
    assert_response :unprocessable_entity
  end

  test "another host cannot open the property" do
    other = Organization.create!(name: "Other Host", kind: "host")
    user = other.users.create!(name: "Olga", email_address: "olga@example.com", password: "password123", role: :owner)
    sign_in_as user
    get property_path(@property)
    assert_redirected_to dashboard_path
  end

  test "sync now" do
    sign_in_as users(:host_owner)
    stub_fetch do
      post sync_calendar_feed_path(calendar_feeds(:cottage_airbnb))
    end
    assert_redirected_to @property
    assert_equal 3, @property.turnovers.count
  end

  test "archive" do
    sign_in_as users(:host_owner)
    delete property_path(@property)
    assert @property.reload.archived?
  end

  test "access notes are encrypted at rest" do
    @property.update!(access_notes: "Lockbox 4321")
    raw = Property.connection.select_value("SELECT access_notes FROM properties WHERE id = #{@property.id}")
    assert_not_includes raw, "4321"
  end
end
