require "test_helper"

module Admin
  class SocialLinksControllerTest < ActionDispatch::IntegrationTest
    include SessionTestHelper

    setup do
      @original_username = ENV["SUPERADMIN_USER"]
      @original_password = ENV["SUPERADMIN_PASSWORD"]
      ENV["SUPERADMIN_USER"] = "admin"
      ENV["SUPERADMIN_PASSWORD"] = "secret"
    end

    teardown do
      ENV["SUPERADMIN_USER"] = @original_username
      ENV["SUPERADMIN_PASSWORD"] = @original_password
    end

    test "asks for the admin login" do
      get edit_admin_social_links_url
      assert_response :unauthorized

      patch admin_social_links_url, params: { social_links: { instagram: "@minegocio" } }
      assert_response :unauthorized
      assert_nil SocialLinks.first
    end

    test "a signed-in person who is not the admin cannot change the links" do
      sign_in_as users(:one)

      patch admin_social_links_url, params: { social_links: { instagram: "@minegocio" } }

      assert_response :unauthorized
      assert_nil SocialLinks.first
    end

    test "shows one field per network, filled with the saved links" do
      SocialLinks.create!(instagram: "@minegocio")

      get edit_admin_social_links_url, headers: superadmin_headers

      assert_response :success
      SocialLinks::NETWORKS.each_key { |network| assert_select "input[name='social_links[#{network}]']" }
      assert_select "input[name='social_links[instagram]'][value='https://www.instagram.com/minegocio']"
    end

    test "saves one network by its username and another by its link" do
      patch admin_social_links_url, headers: superadmin_headers,
        params: { social_links: { instagram: "@minegocio", facebook: "https://www.facebook.com/minegocio?ref=share", tiktok: "" } }

      assert_redirected_to edit_admin_social_links_url
      assert_equal I18n.t("admin.social_links.update.notice"), flash[:notice]
      assert_equal({ instagram: "https://www.instagram.com/minegocio", facebook: "https://www.facebook.com/minegocio" }, SocialLinks.current.links)
    end

    test "an empty field removes a saved network" do
      SocialLinks.create!(instagram: "@minegocio", facebook: "minegocio")

      patch admin_social_links_url, headers: superadmin_headers, params: { social_links: { instagram: "", facebook: "minegocio" } }

      assert_equal %i[facebook], SocialLinks.current.links.keys
    end

    test "a link of another site saves nothing and says so next to its field" do
      SocialLinks.create!(instagram: "@minegocio")

      patch admin_social_links_url, headers: superadmin_headers,
        params: { social_links: { instagram: "https://otrositio.example/minegocio", facebook: "minegocio" } }

      assert_response :unprocessable_content
      assert_select "#social_links_instagram[aria-invalid=true][aria-describedby=social_links_instagram_error]"
      assert_select "#social_links_instagram_error", text: SocialLinks.new.errors.generate_message(:instagram, :invalid)
      assert_select "input[name='social_links[instagram]'][value='https://otrositio.example/minegocio']"
      assert_equal({ instagram: "https://www.instagram.com/minegocio" }, SocialLinks.current.links)
    end

    private

    def superadmin_headers
      { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "secret") }
    end
  end
end
