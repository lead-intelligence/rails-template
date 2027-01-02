require "test_helper"

class LiveDemo::Unlisted < LiveDemo::Sessions
  def template = "unlisted/index"
end

class LiveDemosControllerTest < ActionDispatch::IntegrationTest
  test "a visitor with no session sees a demo alone, under the page's own title" do
    get live_demo_url("sessions")

    assert_response :success
    assert_select "title", "#{I18n.t('live_demos.show.title')} | #{I18n.t('app_name')}"
    assert_select "h1", I18n.t("live_demos.show.title")
    assert_select "figure[data-controller=live-demo] [inert] #sessions li", 3
  end

  test "a demo that is not available, or does not exist, has no page" do
    get live_demo_url("unlisted")
    assert_response :not_found

    get live_demo_url("nothing")
    assert_response :not_found
  end

  test "the page does not preload the player, which loads when the demo comes into view" do
    get live_demo_url("sessions")

    assert_select "link[rel=modulepreload][href*='/live_demo-']", count: 0
    assert_select "script[type=importmap]", text: /"live_demo":/
    assert_select "link[rel=modulepreload][href*='/load_live_demo-']", count: 1
  end
end
