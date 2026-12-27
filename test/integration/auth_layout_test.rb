require "test_helper"

class AuthLayoutTest < ActionDispatch::IntegrationTest
  NATIVE = { "User-Agent" => "Mozilla/5.0 (iPhone) Charco Mobile iOS/1.0/1 iOS/26.0/23A1 CharcoMobile/#{CharcoMobile::VERSION}" }.freeze

  ENTRIES = {
    "sessions.new" => -> { new_session_path },
    "registrations.new" => -> { new_registration_path },
    "passwords.new" => -> { new_password_path },
    "passwords.edit" => -> { edit_password_path(users(:one).password_reset_token) },
    "email_confirmations.new" => -> { new_email_confirmation_path }
  }.freeze

  test "every entry page draws the business beside its form, says what it is for and leads back home" do
    ENTRIES.each do |scope, path|
      get instance_exec(&path)

      assert_select "header.auth-cover", { count: 1 }, scope
      assert_select "header", text: /#{Regexp.escape(I18n.t("app_name"))}.*#{Regexp.escape(I18n.t("app_tagline"))}/m
      assert_select "main h1", I18n.t("#{scope}.title")
      assert_select "main h1 + p", I18n.t("#{scope}.lead")
      assert_select "a[href='#{root_path}']", I18n.t("layouts.auth.back")
      assert_select "footer a[href='https://atelier.flumini.cloud']"
    end
  end

  test "every field of an entry page has a label of its own" do
    ENTRIES.each do |scope, path|
      get instance_exec(&path)

      fields = css_select("main form input:not([type=hidden]):not([type=submit])")
      assert_not_empty fields, scope
      fields.each { |field| assert_select "main label[for='#{field["id"]}']", { minimum: 1 }, "#{scope}: #{field["id"]}" }
    end
  end

  test "the entry pages speak the visitor's language" do
    get new_registration_path, headers: { "Accept-Language" => "en" }

    assert_select "main h1 + p", I18n.t("registrations.new.lead", locale: :en)
    assert_select "label[for=user_email_address]", I18n.t("activerecord.attributes.user.email_address", locale: :en)
    assert_select "a[href='#{root_path}']", I18n.t("layouts.auth.back", locale: :en)
  end

  test "the sign-up form names its fields in Spanish too" do
    get new_registration_path

    assert_select "label[for=user_name]", I18n.t("activerecord.attributes.user.name", locale: :es)
    assert_select "label[for=user_email_address]", I18n.t("activerecord.attributes.user.email_address", locale: :es)
    assert_select "label[for=user_password]", I18n.t("activerecord.attributes.user.password", locale: :es)
  end

  test "sign-in and sign-up lead to each other" do
    get new_session_path
    assert_select "main a[href='#{new_registration_path}']", I18n.t("sessions.new.sign_up")
    assert_select "main a[href='#{new_password_path}']", I18n.t("sessions.new.forgot_password")

    get new_registration_path
    assert_select "main a[href='#{new_session_path}']", I18n.t("registrations.new.sign_in")
  end

  test "the cover is the theme until the app puts a photo in public, the light format first" do
    get new_session_path
    assert_select "header.auth-cover img", false

    with_public_files("cover.jpg") { get new_session_path }
    assert_select "header img[src='/cover.jpg'][alt='']"
    assert_select "header.auth-cover", false

    with_public_files("cover.jpg", "cover.webp") { get new_session_path }
    assert_select "header img[src='/cover.webp']"
  end

  test "the native app keeps the form and the business, without the web top row and the credit" do
    get new_session_path, headers: NATIVE

    assert_select "body.native-inset"
    assert_select "[data-native-identity='']"
    assert_select "header.auth-cover"
    assert_select "main form[action='#{session_url}']"
    assert_select "a[href='#{root_path}']", false
    assert_select "footer", false
  end

  test "a signed-in person on an entry page keeps the native tab bar" do
    post session_url, params: { email_address: users(:one).email_address, password: "password" }

    get new_password_path, headers: NATIVE

    assert_select "[data-native-tabs]"
    assert_select "body.native-inset"
  end

  private

  def with_public_files(*names)
    public_folder = Rails.application.paths["public"].to_a
    Dir.mktmpdir do |dir|
      names.each { |name| FileUtils.touch(File.join(dir, name)) }
      Rails.application.paths["public"] = dir
      yield
    end
  ensure
    Rails.application.paths["public"] = public_folder
  end
end
