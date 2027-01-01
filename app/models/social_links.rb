class SocialLinks < ApplicationRecord
  NETWORKS = {
    instagram: { domains: %w[instagram.com], username: "https://www.instagram.com/%s" },
    facebook: { domains: %w[facebook.com fb.com fb.me], username: "https://www.facebook.com/%s", keep: "id" },
    whatsapp: { domains: %w[wa.me whatsapp.com], number: "https://wa.me/%s" },
    tiktok: { domains: %w[tiktok.com], username: "https://www.tiktok.com/@%s" },
    youtube: { domains: %w[youtube.com youtu.be], username: "https://www.youtube.com/@%s" },
    x: { domains: %w[x.com twitter.com], username: "https://x.com/%s" },
    linkedin: { domains: %w[linkedin.com lnkd.in], username: "https://www.linkedin.com/company/%s" },
    pinterest: { domains: %w[pinterest.* pin.it], username: "https://www.pinterest.com/%s" },
    telegram: { domains: %w[t.me telegram.me], username: "https://t.me/%s" },
    threads: { domains: %w[threads.com threads.net], username: "https://www.threads.com/@%s" },
    google_maps: { domains: %w[google.*/maps maps.google.* maps.app.goo.gl goo.gl/maps g.page], query: true }
  }.freeze
  COUNTRY_DOMAIN = '(?:com?(?:\.[a-z]{2})?|[a-z]{2})'

  NETWORKS.each do |network, rules|
    hosts = rules[:domains].map { Regexp.escape(it).sub("\\*") { COUNTRY_DOMAIN } }.join("|")
    normalizes network, with: ->(value) { link(value.strip, **rules).presence }
    validates network, allow_nil: true,
      format: { with: %r{\Ahttps://(?:[a-z0-9-]+\.)*(?:#{hosts})(?:[/?#][^\s"<>]*)?\z}i }
  end

  def self.current
    first || new
  end

  def self.link(value, username: nil, number: nil, query: false, keep: nil, **)
    if value.include?("/")
      link = value.sub(%r{\A(?:https?://)?}i, "https://")
      phone = number && link[/[?&]phone=(\d+)/, 1]
      return format(number, phone) if phone
      return link if query

      [ link.sub(/\?.*/, ""), keep && link[/[?&](#{keep}=\w+)/, 1] ].compact.join("?")
    elsif number && value.match?(/\A\+?[\d\s().-]+\z/)
      format(number, value.delete("^0-9"))
    else
      name = value[/\A@?([\w.-]+)\z/, 1]
      username && name ? format(username, name) : value
    end
  end
  private_class_method :link

  def links
    NETWORKS.keys.index_with { self[it] }.compact
  end

  def profile_urls
    links.except(:whatsapp).values
  end
end
