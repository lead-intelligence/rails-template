class LiveDemo::Sessions < LiveDemo
  def template = "active_sessions/index"
  def route = :active_sessions_path

  def assigns = listing(this_device, laptop, phone)
  def current = { session: this_device }

  def results(assigns)
    (assigns[:sessions] - [ this_device ])
      .to_h { [ paths.active_session_path(it), listing(*assigns[:sessions] - [ it ]) ] }
      .merge(paths.revoke_others_active_sessions_path => listing(this_device))
  end

  def steps
    [
      { target: "#sessions li:nth-child(3)", action: "point", caption: :point },
      { target: "#sessions form[action='#{paths.active_session_path(phone)}'] button", action: "click", caption: :revoke },
      { target: "[data-turbo-confirm-confirm]", action: "click", caption: :confirm },
      { target: "#sessions li:last-child", action: "point", caption: :done }
    ]
  end

  private
    def listing(*sessions)
      { sessions:, pagy: Pagy::Offset.new(count: sessions.size, page: 1) }
    end

    def this_device
      @this_device ||= Session.new(id: -1, ip_address: "203.0.113.24", created_at: 2.hours.ago,
        user_agent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_6) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Safari/605.1.15")
    end

    def laptop
      @laptop ||= Session.new(id: -2, ip_address: "198.51.100.7", created_at: 3.days.ago,
        user_agent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36")
    end

    def phone
      @phone ||= Session.new(id: -3, ip_address: "192.0.2.58", created_at: 12.days.ago,
        user_agent: "Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148")
    end
end
