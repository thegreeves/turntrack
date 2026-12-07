require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "landing page" do
    get root_path
    assert_response :success
    assert_select "h1", /on track/
  end

  test "signed-in users go to their dashboard" do
    sign_in_as users(:host_owner)
    get root_path
    assert_redirected_to dashboard_path
  end
end
