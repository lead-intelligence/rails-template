require "test_helper"

class BusinessMetricsTest < ActiveSupport::TestCase
  test "every metric has a label in every locale" do
    missing = BusinessMetrics.weekly.product(I18n.available_locales).reject do |metric, locale|
      I18n.exists?("business_metrics.#{metric.key}", locale: locale, fallback: false)
    end

    assert_empty missing.map { |metric, locale| "#{locale}.business_metrics.#{metric.key}" }
  end
end
