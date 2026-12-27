require "application_system_test_case"

class SocialLinksTest < ApplicationSystemTestCase
  setup do
    @original_user = ENV["SUPERADMIN_USER"]
    @original_password = ENV["SUPERADMIN_PASSWORD"]
    ENV["SUPERADMIN_USER"] = "superadmin"
    ENV["SUPERADMIN_PASSWORD"] = "secret"
    page.driver.current_page.network.authorize(user: "superadmin", password: "secret")
  end

  teardown do
    ENV["SUPERADMIN_USER"] = @original_user
    ENV["SUPERADMIN_PASSWORD"] = @original_password
  end

  test "the admin loads the networks, and visitors see them on the home page and in the blog's footer" do
    visit edit_admin_social_links_url

    fill_in "Instagram", with: "@minegocio"
    fill_in "WhatsApp", with: "+54 9 11 1234 5678"
    fill_in "TikTok", with: "https://otrositio.example/minegocio"
    click_button t("admin.social_links.edit.save")

    assert_selector "#social_links_tiktok[aria-invalid=true]"
    assert_accessible

    fill_in "TikTok", with: "@minegocio"
    fill_in "Google Maps", with: "https://maps.app.goo.gl/AbC123"
    click_button t("admin.social_links.edit.save")

    assert_text t("admin.social_links.update.notice")
    assert_field "Instagram", with: "https://www.instagram.com/minegocio"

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
