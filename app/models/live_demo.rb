class LiveDemo
  def self.all
    Rails.autoloaders.main.eager_load_dir(Rails.root.join("app/models/live_demo"))
    descendants.map(&:new)
  end

  def self.find(name)
    all.find { it.name == name.to_s }
  end

  def self.find_available(name, lookup_context)
    demo = find(name)
    demo if demo&.available?(lookup_context)
  end

  def name
    self.class.name.demodulize.underscore
  end

  def available?(lookup_context)
    lookup_context.exists?(template) && paths.respond_to?(route)
  end

  def description
    I18n.t("live_demos.#{name}.description")
  end

  def caption(step)
    I18n.t("live_demos.#{name}.steps.#{step[:caption]}")
  end

  def current
    {}
  end

  def results(_assigns)
    {}
  end

  private
    def paths
      Rails.application.routes.url_helpers
    end
end
