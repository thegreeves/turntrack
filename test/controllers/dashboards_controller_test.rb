require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "requires sign-in" do
    get dashboard_path
    assert_redirected_to new_session_path
  end

  test "hosts see the host dashboard" do
    sign_in_as users(:host_owner)
    get dashboard_path
    assert_response :success
    assert_select "h2", "Add your first property"
  end

  test "cleaners see the cleaning dashboard" do
    sign_in_as users(:cleaner)
    get dashboard_path
    assert_response :success
    assert_select "h2", "No turnovers yet"
  end
end
