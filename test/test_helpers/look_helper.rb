module LookHelper
  FIORE = { "name" => "Fiore Helados", "language" => "en", "tagline" => "Helado artesanal desde 1998",
    "logo" => "logo.png", "colors" => [ "#c2185b", "#fff3e0" ], "photos" => [ "photo-1.jpg" ],
    "products" => [ { "name" => "Cucurucho", "price" => "$ 2.500" }, { "name" => "Kilo", "price" => nil } ],
    "hours" => "Mar a Dom 14 a 23" }.freeze

  def write_look(dir, data, files = {})
    files.each { |name, body| File.binwrite(File.join(dir, name), body) }
    File.join(dir, "look.json").tap { File.write(it, data.is_a?(String) ? data : data.to_json) }
  end

  def forget_look
    Look.remove_instance_variable(:@current) if Look.instance_variable_defined?(:@current)
  end

  def with_look(data = FIORE, files = { "logo.png" => "logo", "photo-1.jpg" => "photo" })
    texts = I18n.available_locales.to_h { [ it, { app_name: I18n.t("app_name", locale: it), app_tagline: I18n.t("app_tagline", locale: it) } ] }
    default_locale, locale = I18n.default_locale, I18n.locale
    Dir.mktmpdir do |dir|
      look = Look.read(write_look(dir, data, files))
      Look.instance_variable_set(:@current, look)
      look.apply
      yield look
    end
  ensure
    forget_look
    I18n.default_locale, I18n.locale = default_locale, locale
    texts.each { |code, keys| I18n.backend.store_translations(code, keys) }
  end
end
