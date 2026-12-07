require "test_helper"

class OrganizationsControllerTest < ActionDispatch::IntegrationTest
  test "owners can update settings" do
    sign_in_as users(:cleaning_owner)
    patch organization_path, params: { organization: { name: "Sparkle & Shine", time_zone: "Central Time (US & Canada)" } }
    assert_redirected_to dashboard_path
    assert_equal "Sparkle & Shine", organizations(:sparkle).reload.name
  end

  test "cleaners cannot change business settings" do
    sign_in_as users(:cleaner)
    patch organization_path, params: { organization: { name: "Hijacked" } }
    assert_equal "Sparkle Cleaning Co.", organizations(:sparkle).reload.name
  end
end
