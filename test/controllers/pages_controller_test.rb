require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  include SessionTestHelper

  test "home is public and renders meta title" do
    get root_url
    assert_response :success
    assert_select "title", "#{I18n.t('app_name')} — #{I18n.t('app_tagline')}"
  end

  test "home sends a signed-in user to the signed-in home" do
    sign_in_as users(:one)
    get root_url
    assert_redirected_to chats_url
  end

  test "home shows the loaded networks with their names, in the page and in its footer, opening in a new tab" do
    SocialLinks.create!(instagram: "@minegocio", whatsapp: "+54 9 11 1234-5678")

    get root_url

    assert_select "section h2", I18n.t("shared.social_links.heading")
    assert_select "section a[href='https://www.instagram.com/minegocio'][target=_blank][rel=noopener]" \
      "[aria-label=?]", I18n.t("shared.social_links.link", network: "Instagram", business: I18n.t("app_name"))
    assert_select "footer", 1
    assert_select "footer a[href='https://wa.me/5491112345678'][target=_blank]"
    assert_select "a[href*='tiktok']", false
    assert_select "a[target=_blank] svg[aria-hidden=true]", 4
  end

  test "home shows no title and no space for networks when none is loaded" do
    SocialLinks.create!(instagram: "")

    get root_url

    assert_select "h2", false
    assert_select "ul[aria-label=?]", I18n.t("shared.social_links.label", business: I18n.t("app_name")), false
    assert_select "footer > *", 1
    assert_select "footer p span", I18n.t("shared.credits.copyright", year: Time.current.year, app: I18n.t("app_name"))
  end

  test "home tells search engines the business and its profiles, without WhatsApp" do
    SocialLinks.create!(instagram: "@minegocio", whatsapp: "5491112345678")

    get root_url

    data = JSON.parse(css_select("script[type='application/ld+json']").sole.text)
    assert_equal({ "@context" => "https://schema.org", "@type" => "Organization", "name" => I18n.t("app_name"),
      "url" => root_url, "sameAs" => [ "https://www.instagram.com/minegocio" ] }, data)
  end

  test "home's business data lists no profiles when none is loaded" do
    get root_url

    assert_not JSON.parse(css_select("script[type='application/ld+json']").sole.text).key?("sameAs")
  end
end
