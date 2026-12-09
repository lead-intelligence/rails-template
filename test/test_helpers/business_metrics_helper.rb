module BusinessMetricsHelper
  def with_business_metrics(metrics, &)
    swap_business_metrics(:weekly, metrics, &)
  end

  def with_business_time_zone(zone, &)
    swap_business_metrics(:time_zone, ActiveSupport::TimeZone[zone], &)
  end

  def with_business_metric_labels(labels)
    I18n.backend.store_translations(I18n.locale, business_metrics: labels)
    yield
  ensure
    I18n.backend.reload!
  end

  private

  def swap_business_metrics(name, value)
    original = BusinessMetrics.method(name)
    BusinessMetrics.define_singleton_method(name) { value }
    yield
  ensure
    BusinessMetrics.define_singleton_method(name, original)
  end
end
