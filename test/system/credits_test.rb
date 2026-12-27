require "application_system_test_case"

class CreditsTest < ApplicationSystemTestCase
  test "the credit stays at the bottom of a short page and clear of the support button on a phone" do
    sign_in_via_browser(users(:one))

    assert_equal 0, page.evaluate_script("document.documentElement.scrollHeight - window.innerHeight")
    assert_equal page.evaluate_script("window.innerHeight"), page.evaluate_script("document.querySelector('footer').getBoundingClientRect().bottom")

    page.current_window.resize_to(390, 844)
    page.execute_script("window.scrollTo(0, document.documentElement.scrollHeight)")

    credit = page.evaluate_script("document.querySelector('footer p').getBoundingClientRect().toJSON()")
    launcher = page.evaluate_script("document.querySelector('.support-launcher').getBoundingClientRect().toJSON()")
    assert_operator credit["bottom"], :<=, launcher["top"]
  ensure
    page.current_window.resize_to(1400, 1400)
  end
end
