require "test_helper"

class LookTest < ActiveSupport::TestCase
  include LookHelper

  test "a look reads the business's name, words, files, colours, products and hours" do
    Dir.mktmpdir do |dir|
      look = Look.read(write_look(dir, FIORE))

      assert_equal "Fiore Helados", look.name
      assert_equal "Helado artesanal desde 1998", look.tagline
      assert_equal "Mar a Dom 14 a 23", look.hours
      assert_equal :en, look.language
      assert_equal "logo.png", look.logo
      assert_equal [ "photo-1.jpg" ], look.photos
      assert_equal [ "#c2185b", "#fff3e0" ], [ look.primary, look.secondary ]
      assert_equal [ Look::Product.new(name: "Cucurucho", price: "$ 2.500"), Look::Product.new(name: "Kilo", price: nil) ], look.products
    end
  end

  test "a look needs a name and a readable file" do
    Dir.mktmpdir do |dir|
      assert_nil Look.read(write_look(dir, FIORE.merge("name" => " ")))
      assert_nil Look.read(write_look(dir, "{not json"))
      assert_nil Look.read(write_look(dir, [ FIORE ]))
      assert_nil Look.read(dir)
      assert_nil Look.read(File.join(dir, "missing.json"))
      assert_nil Look.read(nil)
    end
  end

  test "only a name gives a look with nothing else" do
    Dir.mktmpdir do |dir|
      look = Look.read(write_look(dir, { "name" => "Fiore" }))

      assert_equal [ nil, nil, nil, nil, nil, nil, [], [] ],
        [ look.tagline, look.hours, look.language, look.logo, look.primary, look.secondary, look.photos, look.products ]
      assert_nil look.theme
    end
  end

  test "a colour that is not #rrggbb, a language the app lacks and a product without a name are left out" do
    Dir.mktmpdir do |dir|
      look = Look.read(write_look(dir, FIORE.merge("colors" => [ "red", "#c2185b" ], "language" => "it",
        "products" => [ { "price" => "$ 1" }, "Kilo", { "name" => "Kilo", "price" => 2500 } ])))

      assert_nil look.primary
      assert_equal "#c2185b", look.secondary
      assert_nil look.language
      assert_equal [ Look::Product.new(name: "Kilo", price: nil) ], look.products
    end
  end

  test "the app serves only the files the look names, from the look's folder" do
    Dir.mktmpdir do |dir|
      FileUtils.mkdir(File.join(dir, "folder"))
      look = Look.read(write_look(dir, FIORE.merge("logo" => "../look.json", "photos" => [ "photo-1.jpg", "folder", ".hidden", "missing.jpg" ]),
        "photo-1.jpg" => "photo", ".hidden" => "secret", "look.png" => "other"))

      assert_nil look.logo
      assert_equal [ "photo-1.jpg", "folder", "missing.jpg" ], look.photos
      assert_equal "photo", look.file("photo-1.jpg")
      assert_nil look.file("folder")
      assert_nil look.file("missing.jpg")
      assert_nil look.file("look.png")
      assert_nil look.file("../look.json")
    end
  end

  test "the theme takes the business's colours, with black or white text, whichever reads better on each" do
    Dir.mktmpdir do |dir|
      theme = Look.read(write_look(dir, FIORE)).theme

      assert_includes theme, "--color-primary:#c2185b !important;--color-primary-content:#ffffff !important"
      assert_includes theme, "--color-secondary:#fff3e0 !important;--color-secondary-content:#000000 !important"
      assert_includes Look.read(write_look(dir, { "name" => "Fiore", "colors" => [ "#00ff00" ] })).theme,
        "--color-primary-content:#000000"
    end
  end

  test "the current look is the one ATELIER_LOOK names, read once" do
    forget_look
    Dir.mktmpdir do |dir|
      ENV["ATELIER_LOOK"] = write_look(dir, FIORE)

      assert_equal "Fiore Helados", Look.current.name
      ENV["ATELIER_LOOK"] = nil
      assert_equal "Fiore Helados", Look.current.name
      assert_equal "Cucurucho", Look.products.first.name
    end
  ensure
    ENV.delete("ATELIER_LOOK")
    forget_look
  end

  test "without a look there are no products" do
    forget_look

    assert_nil Look.current
    assert_empty Look.products
  end

  test "a look names the app and sets its default language" do
    with_look do
      assert_equal "Fiore Helados", I18n.t("app_name", locale: :es)
      assert_equal "Fiore Helados", I18n.t("app_name", locale: :en)
      assert_equal "Helado artesanal desde 1998", I18n.t("app_tagline", locale: :es)
      assert_equal :en, I18n.default_locale
    end

    with_look({ "name" => "Fiore" }) do
      assert_equal "Fiore", I18n.t("app_name")
      assert_not_equal "Helado artesanal desde 1998", I18n.t("app_tagline")
      assert_equal :es, I18n.default_locale
    end
  end
end
