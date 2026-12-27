require "test_helper"

class ShareCardTest < ActionDispatch::IntegrationTest
  include SessionTestHelper

  test "the home is titled by the business and what it does, with a card of the app's icon" do
    get root_url(utm_source: "whatsapp")

    assert_select "link[rel='canonical'][href='http://www.example.com/']"
    assert_select "meta[property='og:url'][content='http://www.example.com/']"
    assert_select "meta[property='og:title'][content=?]", "#{I18n.t('app_name')} — #{I18n.t('app_tagline')}"
    assert_select "meta[property='og:description'][content=?]", I18n.t("pages.home.meta_description", app_name: I18n.t("app_name"))
    assert_select "meta[property='og:site_name'][content=?]", I18n.t("app_name")
    assert_select "meta[property='og:locale'][content=?]", I18n.t("og_locale")
    assert_select "meta[property='og:image'][content='http://www.example.com/icon.png']"
    assert_select "meta[property='og:image:alt'][content=?]", I18n.t("app_name")
    assert_select "meta[name='twitter:card'][content='summary']"
    assert_select "meta[name='robots']", false
  end

  test "another public page shares its title then the business, at its address without the query" do
    get blog_url(page: 1)

    assert_select "meta[property='og:title'][content=?]", "#{I18n.t('blog.index.meta_title')} | #{I18n.t('app_name')}"
    assert_select "link[rel='canonical'][href='http://www.example.com/blog']"
  end

  test "a public page without a description of its own takes the tagline" do
    get new_session_url

    assert_select "meta[name='description'][content=?]", I18n.t("app_tagline")
    assert_select "meta[property='og:description'][content=?]", I18n.t("app_tagline")
    assert_select "meta[name='robots']", false
  end

  test "the app's share image replaces its icon, with the large card" do
    public_folder = Rails.application.paths["public"].to_a
    Dir.mktmpdir do |dir|
      FileUtils.touch(File.join(dir, "og-image.png"))
      Rails.application.paths["public"] = dir
      get root_url
    end

    assert_select "meta[property='og:image'][content='http://www.example.com/og-image.png']"
    assert_select "meta[name='twitter:card'][content='summary_large_image']"
  ensure
    Rails.application.paths["public"] = public_folder
  end

  test "a page behind sign-in says noindex and has no canonical URL" do
    sign_in_as users(:one)

    get edit_profile_url

    assert_select "meta[name='robots'][content='noindex']"
    assert_select "link[rel='canonical']", false
  end
end
