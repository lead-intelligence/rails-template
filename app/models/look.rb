class Look
  COLOR = /\A#\h{6}\z/
  FILE_NAME = /\A\w[\w.-]*\z/
  LUMINANCE = [ 0.2126, 0.7152, 0.0722 ].freeze
  Product = Data.define(:name, :price)

  attr_reader :name, :tagline, :hours, :language, :logo, :photos, :primary, :secondary, :products

  def self.current
    return @current if defined?(@current)

    @current = read(ENV["ATELIER_LOOK"])
  end

  def self.products
    current&.products || []
  end

  def self.read(path)
    data = JSON.parse(File.read(path.to_s))
    new(File.dirname(path), data) if data.is_a?(Hash) && text(data["name"])
  rescue SystemCallError, JSON::ParserError
    nil
  end

  def self.text(value)
    value.strip.presence if value.is_a?(String)
  end

  def initialize(folder, data)
    @folder = Pathname(folder)
    @name, @tagline, @hours = data.values_at("name", "tagline", "hours").map { self.class.text(it) }
    @language = I18n.available_locales.find { it.to_s == data["language"] }
    @logo = data["logo"].to_s[FILE_NAME]
    @photos = Array(data["photos"]).filter_map { it.to_s[FILE_NAME] }
    @primary, @secondary = Array(data["colors"]).first(2).map { it.to_s[COLOR] }
    @products = Array(data["products"]).filter_map { product(it) }
  end

  def apply
    I18n.default_locale = language || I18n.default_locale
    I18n.eager_load!
    I18n.available_locales.each do |locale|
      I18n.backend.store_translations(locale, { app_name: name, app_tagline: tagline }.compact)
    end
  end

  def file(file_name)
    path = @folder.join(file_name.to_s)
    path.binread if [ logo, *photos ].include?(file_name) && path.file?
  end

  def theme
    colors = { primary:, secondary: }.compact
    return if colors.empty?

    ":root{#{colors.map { |role, color| "--color-#{role}:#{color} !important;--color-#{role}-content:#{content(color)} !important" }.join(";")}}"
  end

  private

  def product(item)
    Product.new(name: self.class.text(item["name"]), price: self.class.text(item["price"])) if item.is_a?(Hash) && self.class.text(item["name"])
  end

  def content(color)
    channels = color.delete("#").scan(/../).map { it.hex / 255.0 }
    luminance = channels.map { it <= 0.04045 ? it / 12.92 : ((it + 0.055) / 1.055)**2.4 }.zip(LUMINANCE).sum { |channel, weight| channel * weight }
    (luminance + 0.05) / 0.05 > 1.05 / (luminance + 0.05) ? "#000000" : "#ffffff"
  end
end
