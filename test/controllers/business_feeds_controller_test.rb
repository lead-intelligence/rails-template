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

  test "the template's feed has no metrics" do
    get business_feed_url, headers: bearer(TOKEN)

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

  test "repeated polling is rate limited" do
    BusinessFeedsController::RATE_LIMIT.times { get business_feed_url, headers: bearer(TOKEN) }

    get business_feed_url, headers: bearer(TOKEN)

    assert_response :too_many_requests
  end

  private

  def bearer(token)
    { "Authorization" => ActionController::HttpAuthentication::Token.encode_credentials(token) }
  end
end
