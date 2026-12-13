require "test_helper"
require "atelier/test_helper"
require "rake"

# atelier-rails tests what it does; this is what it needs from this app.
class AtelierTest < ActionDispatch::IntegrationTest
  include Atelier::TestHelper
  include SessionTestHelper

  setup { Rails.application.load_tasks unless Rake::Task.task_defined?("atelier:owner") }

  test "Atelier reads both feeds with the app's token" do
    with_env("ERROR_FEED_TOKEN" => "feed-token") do
      [ "/error_feed", "/business_feed" ].each do |path|
        get path
        assert_response :unauthorized

        get path, headers: { "Authorization" => "Bearer feed-token" }
        assert_response :success
      end
    end
  end

  test "a new error is queued to be told to Atelier" do
    with_env("PERONIX_ERRORS_URL" => "https://atelier.example/errors", "PERONIX_ERRORS_TOKEN" => "app-token") do
      Rails.error.report(StandardError.new("boom"), handled: true)
    end

    assert_enqueued_with(job: Atelier::ErrorReportJob, args: [ SolidErrors::Occurrence.last ])
  end

  test "the error feed finds when an error was last seen through an index" do
    assert ActiveRecord::Base.connection.index_exists?(:solid_errors_occurrences, [ :error_id, :created_at ])
  end

  test "a browser error is not stored under the route that received the report" do
    sign_in_as users(:one)
    post javascript_errors_url, params: { message: "Cannot read properties of null" }

    assert_response :no_content
    assert_nil SolidErrors::Occurrence.last.context["route"]
  end

  test "the staging link signs in an account that can sign in, and no other" do
    users(:two).update!(deletion_requested_at: Time.current)

    with_atelier_enter_key do
      assert_difference -> { users(:one).sessions.count }, 1 do
        get "/atelier/enter", params: { token: atelier_token(email: users(:one).email_address) }
      end
      assert_redirected_to root_url

      assert_no_difference("Session.count") do
        get "/atelier/enter", params: { token: atelier_token(email: users(:two).email_address) }
      end
      assert_redirected_to new_session_url
    end
  end

  test "Atelier makes the owner's account and lists it first, then the demo accounts" do
    User.update_all(confirmed_at: nil)
    run_task "owner", "EMAIL" => "owner@atelier.test", "PASSWORD" => "a-long-password"
    User.demo_account!("seller", name: "Sam")

    assert User.authenticate_by(email_address: "owner@atelier.test", password: "a-long-password")
    assert_equal [ "owner@atelier.test", "seller@demo.test" ], run_task("people").lines.map { |line| line.split("\t").first }
  end

  test "Atelier gives a person access with a link that opens the form to choose a password" do
    get run_task("access", "EMAIL" => "ana@atelier.test", "NAME" => "Ana").chomp

    assert_response :success
    assert User.find_by!(email_address: "ana@atelier.test").confirmed?
  end

  private

  def run_task(name, env = {})
    task = Rake::Task["atelier:#{name}"]
    task.reenable
    capture_io { with_env(env) { task.invoke } }.first
  end

  def with_env(values)
    before = values.keys.index_with { |key| ENV[key] }
    values.each { |key, value| ENV[key] = value }
    yield
  ensure
    before.each { |key, value| ENV[key] = value }
  end
end
