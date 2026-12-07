require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "requires sign-in" do
    get dashboard_path
    assert_redirected_to new_session_path
  end

  test "new hosts are asked to add a property" do
    org = Organization.create!(name: "Fresh Host", kind: "host")
    sign_in_as org.users.create!(name: "Fran", email_address: "fran@example.com", password: "password123", role: :owner)
    get dashboard_path
    assert_response :success
    assert_select "h2", "Add your first property"
  end

  test "hosts see upcoming turnovers for the next 14 days" do
    property = properties(:cottage)
    feed = calendar_feeds(:cottage_airbnb)
    booking = property.bookings.create!(calendar_feed: feed, uid: "x", check_in: Date.current - 2, check_out: Date.current + 1)
    TurnoverReconciler.new(property).call

    sign_in_as users(:host_owner)
    get dashboard_path
    assert_response :success
    assert_select "h2", "Upcoming turnovers"
    assert_select "h3", "Tomorrow"
    assert_equal 1, booking.reload.departing_turnover.events.count
  end

  test "cleaners see the cleaning dashboard" do
    sign_in_as users(:cleaner)
    get dashboard_path
    assert_response :success
    assert_select "h2", "No turnovers yet"
  end
end
