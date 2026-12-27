require "application_system_test_case"

class CreditsTest < ApplicationSystemTestCase
  LONG_APP_NAME = "Centro Integral de Rehabilitación Física"
  PHONE_WIDTHS = [ 360, 390 ].freeze
  COMPUTER_WIDTHS = [ 768, 1400 ].freeze
  LINE_HEIGHT = 16
  MARGIN = 32

  MEASURE = <<~JS.freeze
    (function () {
      var box = function (element) { return element ? element.getBoundingClientRect().toJSON() : null; };
      var parts = document.querySelectorAll("footer p > span:not([aria-hidden])");
      return {
        footer: box(document.querySelector("footer")),
        text: box(document.querySelector("footer p")),
        copyright: box(parts[0]),
        credit: box(parts[1]),
        launcher: box(document.querySelector(".support-launcher")),
        viewport: window.innerHeight
      };
    })()
  JS

  test "the credit line sits at the bottom, compact and beside the support button, at every width and in both languages" do
    visit new_session_path
    assert_equal 0, page.evaluate_script("document.documentElement.scrollHeight - window.innerHeight")
    assert_equal page.evaluate_script("window.innerHeight"), page.evaluate_script("document.querySelector('footer').getBoundingClientRect().bottom")

    with_app_name(LONG_APP_NAME) do
      [ false, true ].each do |signed_in|
        sign_in_via_browser(users(:one)) if signed_in
        %w[es en].each do |locale|
          page.driver.browser.cookies.set(name: "locale", value: locale, domain: Capybara.current_session.server.host)
          visit(signed_in ? chats_path : root_path)

          (PHONE_WIDTHS + COMPUTER_WIDTHS).each do |width|
            assert_credit_layout(width, signed_in, "#{signed_in ? "signed in" : "signed out"}, #{locale}, #{width}px")
          end
        end
      end
    end
  ensure
    page.current_window.resize_to(1400, 1400)
  end

  private

  def assert_credit_layout(width, signed_in, context)
    page.current_window.resize_to(width, 844)
    page.execute_script("window.scrollTo(0, document.documentElement.scrollHeight)")
    box = page.evaluate_script(MEASURE)
    text, footer, launcher = box.values_at("text", "footer", "launcher")
    lines = (text["height"] / LINE_HEIGHT).round

    assert_equal box["viewport"], footer["bottom"].round, context
    if COMPUTER_WIDTHS.include?(width)
      assert_equal 1, lines, context
    else
      assert_operator box["credit"]["top"], :>, box["copyright"]["top"], context
    end

    if signed_in
      assert_beside_launcher(text, footer, launcher, context)
    else
      assert_nil launcher, context
      assert_operator lines, :<=, 2, context
      assert_equal text["height"] + MARGIN, footer["height"], context
    end
  end

  def assert_beside_launcher(text, footer, launcher, context)
    assert_operator text["right"], :<, launcher["left"], context
    assert_equal [ text["height"], launcher["height"] ].max + MARGIN, footer["height"], context

    launcher_middle = (launcher["top"] + launcher["bottom"]) / 2
    assert_includes text["top"]..text["bottom"], launcher_middle, context
    if text["height"] <= launcher["height"]
      assert_in_delta launcher_middle, (text["top"] + text["bottom"]) / 2, 1, context
    end
  end

  def with_app_name(name)
    originals = I18n.available_locales.index_with { |locale| I18n.t("app_name", locale: locale) }
    I18n.available_locales.each { |locale| I18n.backend.store_translations(locale, app_name: name) }
    yield
  ensure
    originals.each { |locale, original| I18n.backend.store_translations(locale, app_name: original) }
  end
end
