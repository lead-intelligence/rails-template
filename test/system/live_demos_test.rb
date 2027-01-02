require "application_system_test_case"

class LiveDemosTest < ApplicationSystemTestCase
  PLAYER = %r{/live_demo-\w+\.js\z}

  test "every demo plays each of its steps on its real screen" do
    LiveDemo.all.select { it.available?(ApplicationController.new.lookup_context) }.each do |demo|
      visit live_demo_path(demo.name)

      assert_selector "figure[data-live-demo-played], figure[data-live-demo-missing]", wait: demo.steps.size * 4
      missing = find("figure")["data-live-demo-missing"]
      if missing
        step = demo.steps[missing.to_i]
        flunk "The #{demo.name} demo's step #{missing.to_i + 1} (#{step[:caption]}) finds nothing at #{step[:target]}"
      end
    end
  end

  test "with reduced motion the screen stays still, and the visitor tries it with the keyboard and sends nothing" do
    page.driver.browser.page.command("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
    page.visit live_demo_path("sessions")
    sessions = Session.count

    assert_selector "figure[data-live-demo-state=still]"
    assert_no_selector "li.step-primary"
    find_button(t("live_demos.live_demo.try")).send_keys(:enter)
    assert_selector ".live-demo-screen:focus"
    assert_selector "figure[data-live-demo-state=tried] .live-demo-screen:not([inert])"

    within(".live-demo-screen") do
      find("#sessions li:nth-child(3) button").click
      click_button t("shared.confirm_dialog.confirm")
      assert_selector "#sessions li", count: 2

      find("#sessions li:nth-child(2) button").click
      click_button t("shared.confirm_dialog.confirm")
      assert_selector "#sessions li", count: 1

      find("#sessions li button").click
      assert_no_selector "dialog[open]"
      assert_selector "#sessions li", count: 1
    end
    assert_equal sessions, Session.count
    assert_empty page.driver.browser.network.traffic.map { it.request.url }.grep(%r{/active_sessions})

    click_button t("live_demos.live_demo.restart")
    assert_selector ".live-demo-screen[inert] #sessions li", count: 3
    assert_selector "figure[data-live-demo-state=still]"
  end

  test "the player loads when the demo comes into view, stops at a tap, starts again and pauses out of view" do
    page.current_window.resize_to(390, 120)
    page.visit live_demo_path("sessions")
    assert_turbo_ready
    assert_empty page.driver.browser.network.traffic.map { it.request.url }.grep(PLAYER)

    page.current_window.resize_to(390, 844)
    assert_selector "figure[data-live-demo-state=playing]"
    assert_not_empty page.driver.browser.network.traffic.map { it.request.url }.grep(PLAYER)

    find("[data-live-demo-target=frame]").click
    assert_selector "figure[data-live-demo-state=tried] .live-demo-screen:not([inert])"

    click_button t("live_demos.live_demo.restart")
    assert_selector "figure[data-live-demo-state=playing] li[aria-current=step]", text: t("live_demos.sessions.steps.point")

    page.current_window.resize_to(390, 120)
    scroll_to :top
    assert_selector "figure[data-live-demo-state=paused]"
  end
end
