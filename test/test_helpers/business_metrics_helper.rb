module BusinessMetricsHelper
  def with_business_metrics(metrics)
    original = BusinessMetrics.method(:weekly)
    BusinessMetrics.define_singleton_method(:weekly) { metrics }
    yield
  ensure
    BusinessMetrics.define_singleton_method(:weekly, original)
  end

  def with_business_metric_labels(labels)
    I18n.backend.store_translations(I18n.locale, business_metrics: labels)
    yield
  ensure
    I18n.backend.reload!
  end
end
