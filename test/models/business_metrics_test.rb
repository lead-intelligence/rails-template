require "test_helper"

class BusinessMetricsTest < ActiveSupport::TestCase
  include BusinessMetricsHelper

  WEDNESDAY = Date.new(2026, 12, 9)
  MONDAY = Date.new(2026, 12, 7)

  test "no metrics give an empty list" do
    assert_equal({ metrics: [] }, with_business_metrics([]) { BusinessMetrics.feed })
  end

  test "every metric has a label in every locale" do
    missing = BusinessMetrics.weekly.product(I18n.available_locales).reject do |metric, locale|
      I18n.exists?("business_metrics.#{metric.key}", locale: locale, fallback: false)
    end

    assert_empty missing.map { |metric, locale| "#{locale}.business_metrics.#{metric.key}" }
  end

  test "the business zone is the app's default zone" do
    assert_equal Time.zone_default, BusinessMetrics.time_zone
  end

  test "a metric counts five whole weeks, Monday to Sunday in the business's time zone, oldest first" do
    weeks = []
    metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(week) { weeks << week; weeks.size })
    zone = Time.find_zone("Buenos Aires")

    feed = with_business_time_zone(zone.name) do
      with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }
    end

    assert_equal [ 1, 2, 3, 4, 5 ], feed[:metrics].sole[:weeks]
    assert_equal zone.local(2026, 11, 2), weeks.first.begin
    assert_equal zone.local(2026, 12, 6).end_of_day, weeks.last.end
    assert weeks.all? { |week| week.begin.monday? && week.end.sunday? && week.begin.time_zone == zone }
    assert_equal [ 7, 7, 7, 7 ], weeks.map(&:begin).each_cons(2).map { |earlier, later| (later.to_date - earlier.to_date).to_i }
  end

  test "on a Monday the last week is the one that ended yesterday" do
    weeks = []
    metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(week) { weeks << week; 0 })

    with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: MONDAY) } }

    assert_equal MONDAY - 1, weeks.last.end.to_date
    assert_equal MONDAY - 7, weeks.last.begin.to_date
  end

  test "a count metric says what it is, without a currency" do
    metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(_week) { 3 })

    entry = with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }[:metrics].sole

    assert_equal({ key: "visits", label: "Visits", unit: "count", better: "up", weeks: [ 3 ] * 5 }, entry)
  end

  test "a money metric carries its currency, in cents" do
    metric = BusinessMetrics::Weekly.new(key: :sales, unit: :money, currency: "ARS", measure: ->(_week) { 812_000 })

    entry = with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }[:metrics].sole

    assert_equal "money", entry[:unit]
    assert_equal "ARS", entry[:currency]
    assert_equal [ 812_000 ] * 5, entry[:weeks]
  end

  test "a metric where fewer is better says so" do
    metric = BusinessMetrics::Weekly.new(key: :visits, better: :down, measure: ->(_week) { 0 })

    entry = with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }[:metrics].sole

    assert_equal "down", entry[:better]
  end

  test "the label comes from i18n" do
    metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(_week) { 0 })

    entry = with_business_metric_labels(visits: "Visitas") { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }

    assert_equal "Visitas", entry[:metrics].sole[:label]
  end

  test "a metric without a label raises" do
    metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(_week) { 0 })

    assert_raises(I18n::MissingTranslationData) { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }
  end

  test "anything but a whole number raises, so no record or list leaves the app" do
    [ [ 1, 2 ], { total: 1 }, "12", 1.5, nil, users(:one) ].each do |value|
      metric = BusinessMetrics::Weekly.new(key: :visits, measure: ->(_week) { value })

      assert_raises(TypeError, value.inspect) do
        with_labels { with_business_metrics([ metric ]) { BusinessMetrics.feed(today: WEDNESDAY) } }
      end
    end
  end

  test "more metrics than the limit raises" do
    metrics = Array.new(BusinessMetrics::LIMIT + 1) { |i| BusinessMetrics::Weekly.new(key: :"metric_#{i}", measure: ->(_week) { 0 }) }

    assert_raises(ArgumentError) { with_business_metrics(metrics) { BusinessMetrics.feed(today: WEDNESDAY) } }
  end

  private

  def with_labels(&)
    with_business_metric_labels(visits: "Visits", sales: "Sales", &)
  end
end
