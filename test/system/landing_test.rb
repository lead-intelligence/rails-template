require "application_system_test_case"

class LandingTest < ApplicationSystemTestCase
  test "a visitor sees the app's name and a way in" do
    visit root_url
    assert_selector "h1", text: t("app_name")
    assert_text t("pages.home.soon")
    assert_link t("pages.home.sign_in")
  end

  test "a signed-in person opening the landing lands on the signed-in home" do
    sign_in_via_browser(users(:one))
    visit root_url
    assert_current_path chats_path
  end
end
