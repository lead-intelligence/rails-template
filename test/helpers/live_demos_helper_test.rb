require "test_helper"

class LiveDemo::Gone < LiveDemo::Sessions
  def template = "gone/index"
end

class LiveDemo::Stale < LiveDemo::Sessions
  def assigns = { sessions: [] }
end

class LiveDemo::SignIn < LiveDemo
  def template = "sessions/new"
  def route = :new_session_path
  def assigns = {}
  def steps = [ { target: "input[type=email]", action: "type", value: "ana@example.com", caption: :email } ]
end

class LiveDemosHelperTest < ActionView::TestCase
  include QueryCountHelper

  test "a demo shows its real screen, inert and out of search snippets, with its description and a caption per step" do
    @rendered = live_demo("sessions")

    assert_select "figure[data-controller=live-demo][aria-labelledby=sessions-live-demo]" do
      assert_select "[inert][data-nosnippet][data-turbo=false] #sessions li", 3
      assert_select "#sessions-live-demo", I18n.t("live_demos.sessions.description")
      assert_select "ol li", LiveDemo.find("sessions").steps.size
      assert_select "ol li:first-child", I18n.t("live_demos.sessions.steps.point")
      assert_select "button.invisible", I18n.t("live_demos.live_demo.try")
      assert_select "button[hidden]", I18n.t("live_demos.live_demo.restart")
    end
  end

  test "a demo ships its prepared results and its confirm dialog in templates, so no step calls the server" do
    @rendered = live_demo("sessions")

    transitions = JSON.parse(css_select("figure").first["data-live-demo-transitions-value"])
    without_phone = transitions["0"]["/active_sessions/-3"]
    only_this_device = transitions[without_phone.to_s]["/active_sessions/-2"]
    assert_select "template[data-live-demo-target=result]", 3
    assert_select "template[data-state='#{without_phone}'] #sessions form[action^='/active_sessions/-']", 2
    assert_select "template[data-state='#{only_this_device}'] #sessions form", 1
    assert_equal only_this_device, transitions["0"]["/active_sessions/revoke_others"]
    assert_nil transitions["0"]["/active_sessions/-1"]
    assert_select "template[data-live-demo-target=dialog] > dialog"
    assert_select "dialog", 1
    steps = JSON.parse(css_select("figure").first["data-live-demo-steps-value"])
    assert_equal({ "target" => "[data-turbo-confirm-confirm]", "action" => "click" }, steps[2])
  end

  test "a demo whose template or route is missing, or that does not exist, renders nothing" do
    assert_nil live_demo("gone")
    assert_nil live_demo("nothing")
  end

  test "in development, a demo whose screen no longer renders with its assigns raises" do
    Rails.error.debug_mode = true

    assert_raises(ActiveSupport::ErrorReporter::UnexpectedError) { live_demo("stale") }
  ensure
    Rails.error.debug_mode = false
  end

  test "elsewhere, a demo whose screen no longer renders reports the error and renders nothing, so the page still renders" do
    assert_error_reported(ActionView::Template::Error) { assert_nil live_demo("stale") }
  end

  test "the sessions screen renders the real view with three sample sessions and reads no database" do
    demo = LiveDemo.find("sessions")
    screen = nil
    assert_equal 0, queries_to { screen = live_demo_screen(demo, demo.assigns) }

    html = Nokogiri::HTML5.fragment(screen)
    assert_equal I18n.t("active_sessions.index.title"), html.at_css("h1").text
    assert_equal [ "/active_sessions/-1", "/active_sessions/-2", "/active_sessions/-3" ], html.css("#sessions form").pluck("action")
    assert_equal I18n.t("active_sessions.index.this_device"), html.at_css("#sessions li:first-child .badge").text
  end

  test "the screen sees none of the person's session and gives it back afterwards" do
    session = users(:one).sessions.create!(ip_address: "10.9.9.9")
    Current.session = session
    demo = LiveDemo.find("sessions")

    html = Nokogiri::HTML5.fragment(live_demo_screen(demo, demo.assigns))

    assert_equal 1, html.css(".badge").size
    assert_not_includes html.text, "10.9.9.9"
    assert_equal session, Current.session
  ensure
    Current.reset
  end

  test "each step of the sessions demo targets something on its screen or in its confirm dialog" do
    demo = LiveDemo.find("sessions")
    screen = Nokogiri::HTML5.fragment(live_demo_screen(demo, demo.assigns) + render("shared/confirm_dialog"))

    demo.steps.each { |step| assert screen.at_css(step[:target]), "#{step[:caption]} finds nothing at #{step[:target]}" }
  end

  test "a demo that declares only its screen and its steps renders with nobody signed in and has no prepared results" do
    demo = LiveDemo.find("sign_in")

    assert Nokogiri::HTML5.fragment(live_demo_screen(demo, demo.assigns)).at_css("form[action$='/session'] input[type=email]")
    assert_empty demo.results(demo.assigns)
  end
end
