require "test_helper"
require "open3"

class LookIntegrationTest < ActionDispatch::IntegrationTest
  include LookHelper

  test "a page takes the business's name, logo, colours and language" do
    with_look do
      get root_path

      assert_select "html[lang='en']"
      assert_select ".navbar a[href='#{root_path}']", text: /Fiore Helados/
      assert_select ".navbar img[src='#{look_file_path("logo.png")}']"
      assert_select "head style", text: /--color-primary:#c2185b !important/
    end
  end

  test "a look without a logo or colours keeps the icon and the theme" do
    with_look({ "name" => "Fiore" }) do
      get root_path

      assert_select ".navbar a[href='#{root_path}'] svg"
      assert_select "head style", count: 0
    end
  end

  test "the app serves the files the look names, and nothing else" do
    with_look(FIORE, "logo.png" => "logo", "photo-1.jpg" => "photo", "notes.txt" => "notes") do
      get look_file_path("photo-1.jpg")

      assert_response :success
      assert_equal "photo", response.body
      assert_equal "image/jpeg", response.media_type

      get look_file_path("notes.txt")
      assert_response :not_found

      get "/look/..%2Flook.json"
      assert_response :not_found
    end

    get look_file_path("logo.png")
    assert_response :not_found
  end

  test "an app booted with a look sends no mail, whatever its mail settings say" do
    Dir.mktmpdir do |dir|
      script = 'require "./config/environment"; print [ ActionMailer::Base.perform_deliveries, I18n.t("app_name"), I18n.default_locale ].join(",")'
      env = { "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1", "ATELIER_LOOK" => write_look(dir, FIORE) }
      output, status = Open3.capture2e(env, RbConfig.ruby, "-e", script, chdir: Rails.root.to_s)

      assert status.success?, output
      assert_equal "false,Fiore Helados,en", output.lines.last
    end
  end
end
