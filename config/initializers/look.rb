if ENV["ATELIER_LOOK"].present?
  ActiveSupport.on_load(:action_mailer) { self.perform_deliveries = false }
  Rails.application.config.after_initialize { Look.current&.apply }
end
