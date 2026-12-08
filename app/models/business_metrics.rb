class BusinessMetrics
  LIMIT = 8
  WEEKS = 5

  Weekly = Data.define(:key, :unit, :currency, :better, :measure) do
    def initialize(key:, measure:, unit: :count, currency: nil, better: :up)
      super
    end

    def entry(weeks)
      { key: key.to_s, label: I18n.t("business_metrics.#{key}", raise: true), unit: unit.to_s, currency: currency,
        better: better.to_s, weeks: weeks.map { |week| count(week) } }.compact
    end

    private

    def count(week)
      value = measure.call(week)
      raise TypeError, "#{key} must measure a whole number, not #{value.class}" unless value.is_a?(Integer)

      value
    end
  end

  def self.weekly = []

  def self.time_zone = Time.zone_default

  def self.feed(today: nil)
    metrics = weekly
    raise ArgumentError, "at most #{LIMIT} business metrics, got #{metrics.size}" if metrics.size > LIMIT

    Time.use_zone(time_zone) do
      today ||= Date.current
      weeks = WEEKS.downto(1).map { |ago| (today - ago.weeks).in_time_zone.all_week(:monday) }
      { metrics: metrics.map { |metric| metric.entry(weeks) } }
    end
  end
end
