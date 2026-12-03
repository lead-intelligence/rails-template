require "test_helper"
require "open3"

class StagingMailTest < ActiveSupport::TestCase
  test "staging, which alone has ATELIER_ENTER_KEY, sends no email, and production does" do
    script = <<~RUBY
      require "./config/application"
      load "config/environments/production.rb"
      print Rails.application.config.action_mailer.perform_deliveries
    RUBY
    delivers = ->(env) do
      output, status = Open3.capture2e({ "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1" }.merge(env),
        RbConfig.ruby, "-e", script, chdir: Rails.root.to_s)
      assert status.success?, output
      output.lines.last
    end

    assert_equal "false", delivers.({ "ATELIER_ENTER_KEY" => "a-key" }),
      "Staging has no mail server: each email would fail and fill its error feed."
    assert_equal "true", delivers.({ "ATELIER_ENTER_KEY" => nil })
  end
end
