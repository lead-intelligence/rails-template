require "test_helper"

class BusinessFeedsControllerTest < ActionDispatch::IntegrationTest
  include BusinessMetricsHelper

  TOKEN = "feed-token"

  setup do
    @original_token = ENV["ERROR_FEED_TOKEN"]
    ENV["ERROR_FEED_TOKEN"] = TOKEN
  end

  teardown do
    ENV["ERROR_FEED_TOKEN"] = @original_token
  end

  test "an app without a token configured answers not found, even to a bearer" do
    ENV["ERROR_FEED_TOKEN"] = nil

    get business_feed_url, headers: bearer(TOKEN)

    assert_response :not_found
  end

  test "a request without a token is unauthorized" do
    get business_feed_url

    assert_response :unauthorized
  end

  test "a request with the wrong token is unauthorized" do
    get business_feed_url, headers: bearer("wrong")

    assert_response :unauthorized
  end

  test "an app without metrics sends an empty list" do
    with_business_metrics([]) { get business_feed_url, headers: bearer(TOKEN) }

    assert_response :success
    assert_equal({ "metrics" => [] }, response.parsed_body)
  end

  test "each metric comes with its five weeks" do
    metric = BusinessMetrics::Weekly.new(key: :sales, unit: :money, currency: "ARS", measure: ->(_week) { 812_000 })

    with_business_metric_labels(sales: "Ventas") do
      with_business_metrics([ metric ]) { get business_feed_url, headers: bearer(TOKEN) }
    end

    assert_response :success
    assert_equal({ "metrics" => [ { "key" => "sales", "label" => "Ventas", "unit" => "money", "currency" => "ARS",
      "better" => "up", "weeks" => [ 812_000 ] * 5 } ] }, response.parsed_body)
  end

  test "weeks follow the business's time zone, not the server's" do
    sunday_night = users(:one)
    sunday_night.update_column(:created_at, Time.find_zone("Buenos Aires").local(2026, 12, 6, 22))

    travel_to Time.find_zone("Buenos Aires").local(2026, 12, 9, 12) do
      assert_equal [ 0, 0, 0, 0, 1 ], weeks_counting(sunday_night)
    end
  end

  test "today is the business's date, even when it is already Monday on the server" do
    sunday_evening = users(:one)
    sunday_evening.update_column(:created_at, Time.find_zone("Buenos Aires").local(2026, 12, 13, 20))

    travel_to Time.find_zone("Buenos Aires").local(2026, 12, 13, 21, 30) do
      assert_equal [ 0, 0, 0, 0, 0 ], weeks_counting(sunday_evening)
    end
  end

  test "repeated polling is rate limited" do
    BusinessFeedsController::RATE_LIMIT.times { get business_feed_url, headers: bearer(TOKEN) }

    get business_feed_url, headers: bearer(TOKEN)

    assert_response :too_many_requests
  end

  private

  def weeks_counting(user)
    metric = BusinessMetrics::Weekly.new(key: :sign_ups, measure: ->(week) { User.where(id: user.id, created_at: week).count })

    with_business_time_zone("Buenos Aires") do
      with_business_metric_labels(sign_ups: "Altas") do
        with_business_metrics([ metric ]) { get business_feed_url, headers: bearer(TOKEN) }
      end
    end

    assert_response :success
    response.parsed_body["metrics"].sole["weeks"]
  end

  def bearer(token)
    { "Authorization" => ActionController::HttpAuthentication::Token.encode_credentials(token) }
  end
end
