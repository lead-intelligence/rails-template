require "application_system_test_case"

class SocialLinksTest < ApplicationSystemTestCase
  include OwnerTestHelper

  test "the owner opens the screen from their menu and loads the networks, and visitors see them on the home page and in the blog's footer" do
    as_owner do
      sign_in_via_browser users(:one)

      find(".navbar div[role='button']").click
      click_link t("shared.navbar.social_links")

      fill_in "Instagram", with: "@minegocio"
      fill_in "WhatsApp", with: "+54 9 11 1234 5678"
      fill_in "TikTok", with: "https://otrositio.example/minegocio"
      click_button t("social_links.edit.save")

      assert_selector "#social_links_tiktok[aria-invalid=true]"
      assert_accessible

      fill_in "TikTok", with: "@minegocio"
      fill_in "Google Maps", with: "https://maps.app.goo.gl/AbC123"
      click_button t("social_links.edit.save")

      assert_text t("social_links.update.notice")
      assert_field "Instagram", with: "https://www.instagram.com/minegocio"
    end

    page.driver.browser.cookies.clear
    visit root_url

    within "section" do
      assert_selector "h2", text: t("shared.social_links.heading")
      assert_selector "a[target=_blank]", count: 4
      assert_selector "a[href='https://www.tiktok.com/@minegocio'][aria-label='#{t("shared.social_links.link", network: "TikTok", business: t("app_name"))}']"
    end

    visit blog_url

    within "footer" do
      assert_selector "a[href='https://wa.me/5491112345678']"
    end
  end
end
