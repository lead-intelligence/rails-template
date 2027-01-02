require "test_helper"

class LiveDemo::Removed < LiveDemo::Sessions
  def template = "removed/index"
end

class LiveDemo::Unrouted < LiveDemo::Sessions
  def route = :removed_path
end

class LiveDemoTest < ActiveSupport::TestCase
  setup { @views = ApplicationController.new.lookup_context }

  test "the registry finds each demo in its directory by its name" do
    assert_instance_of LiveDemo::Sessions, LiveDemo.find("sessions")
    assert_nil LiveDemo.find("nothing")
  end

  test "a demo is available only while its template and its route exist" do
    assert LiveDemo.find("sessions").available?(@views)
    assert_not LiveDemo.find("removed").available?(@views)
    assert_not LiveDemo.find("unrouted").available?(@views)
  end

  test "the sessions demo holds three unsaved sessions with ids no table has, and the screen after each sign-out" do
    demo = LiveDemo.find("sessions")

    assert_equal [ -1, -2, -3 ], demo.assigns[:sessions].map(&:id)
    assert demo.assigns[:sessions].all?(&:new_record?)
    assert_equal demo.assigns[:sessions].first, demo.current[:session]
    assert_equal({ "/active_sessions/-2" => [ -1, -3 ], "/active_sessions/-3" => [ -1, -2 ], "/active_sessions/revoke_others" => [ -1 ] },
      demo.results(demo.assigns).transform_values { it[:sessions].map(&:id) })
    assert_equal [ "point", "click", "click", "point" ], demo.steps.map { it[:action] }
  end
end
