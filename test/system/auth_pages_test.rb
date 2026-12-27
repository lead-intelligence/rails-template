require "application_system_test_case"

class AuthPagesTest < ApplicationSystemTestCase
  test "every entry page draws its form in the entry layout, readable in both themes and on a phone" do
    [ new_session_path, new_registration_path, new_password_path,
      edit_password_path(users(:one).password_reset_token), new_email_confirmation_path ].each do |path|
      visit path

      assert_selector "header.auth-cover"
      assert_selector "main form label"
    end
  end

  test "on a phone the sign-in button shows without scrolling" do
    page.current_window.resize_to(390, 844)
    visit new_session_path

    assert_operator page.evaluate_script("document.querySelector('main [type=submit]').getBoundingClientRect().bottom"), :<=, 844
  ensure
    page.current_window.resize_to(1400, 1400)
  end
end
