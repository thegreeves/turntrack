require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "shows the sign-up form" do
    get new_registration_path(kind: "cleaning")
    assert_response :success
    assert_select "input[type=radio][value=cleaning][checked]"
  end

  test "signs up and lands on the dashboard" do
    post registration_path, params: { registration: {
      kind: "host", name: "New Host", organization_name: "New Rentals",
      email_address: "new@example.com", password: "password123", time_zone: "Pacific Time (US & Canada)" } }

    assert_redirected_to dashboard_path
    assert cookies[:session_id]
    assert_equal "Pacific Time (US & Canada)", User.find_by(email_address: "new@example.com").organization.time_zone
  end

  test "re-renders the form with errors" do
    post registration_path, params: { registration: { kind: "host", name: "", organization_name: "", email_address: "", password: "" } }
    assert_response :unprocessable_entity
    assert_select "li", /can't be blank/
  end
end
