require "test_helper"

class CreditsTest < ActionDispatch::IntegrationTest
  include SessionTestHelper

  NATIVE = { "User-Agent" => "Mozilla/5.0 (iPhone) Charco Mobile iOS/1.0/1 iOS/26.0/23A1 CharcoMobile/#{CharcoMobile::VERSION}" }.freeze

  test "a signed-out page ends with the app's copyright and the credit to Atelier and its author" do
    travel_to Time.zone.local(2031, 3, 4) do
      get root_url
    end

    assert_equal credit_line(:es), css_select("footer").text.squish
    assert_select "footer" do
      assert_select "a[href='https://atelier.flumini.cloud'][target='_blank'][rel='nofollow noopener']", text: I18n.t("shared.credits.atelier")
      assert_select "a[href='https://costanzo.dev'][target='_blank'][rel='nofollow noopener']", text: I18n.t("shared.credits.author")
      assert_select "a", count: 2
    end
  end

  test "a signed-in page ends with the credit too" do
    sign_in_as users(:one)

    get edit_profile_url

    assert_select "footer a[href='https://atelier.flumini.cloud']", text: I18n.t("shared.credits.atelier")
  end

  test "the credit follows the locale" do
    travel_to Time.zone.local(2031, 3, 4) do
      get root_url, headers: { "Accept-Language" => "en" }
    end

    assert_equal credit_line(:en), css_select("footer").text.squish
  end

  test "the native app shows no credit, signed out or in" do
    get root_url, headers: NATIVE
    assert_select "footer", false

    sign_in_as users(:one)
    get edit_profile_url, headers: NATIVE
    assert_select "footer", false
  end

  test "the documentation pages end with the credit" do
    original = ENV.values_at("SUPERADMIN_USER", "SUPERADMIN_PASSWORD")
    ENV["SUPERADMIN_USER"], ENV["SUPERADMIN_PASSWORD"] = "superadmin", "secret"

    get docs_url, headers: { "Authorization" => "Basic #{Base64.strict_encode64("superadmin:secret")}" }

    assert_select "footer a[href='https://costanzo.dev']", text: I18n.t("shared.credits.author")
  ensure
    ENV["SUPERADMIN_USER"], ENV["SUPERADMIN_PASSWORD"] = original
  end

  private

  def credit_line(locale)
    I18n.with_locale(locale) do
      [ I18n.t("shared.credits.copyright", year: 2031, app: I18n.t("app_name")),
        I18n.t("shared.credits.line_html", atelier: I18n.t("shared.credits.atelier"), author: I18n.t("shared.credits.author")) ].join(" · ")
    end
  end
end
