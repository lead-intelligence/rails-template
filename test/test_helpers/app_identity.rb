class AppIdentity
  TEMPLATE_ICONS = {
    "public/icon.png" => "2e29c62b03e514c5a15f289f8fdc0abca6e22d0e91970503c9e2b7e0552c911c",
    "public/icon.svg" => "601dfb4db252852f3880ffc355bce0d4507b01afca6879189d10a65470ae6e3a"
  }.freeze
  TEMPLATE_SHARE_IMAGE = "25855dfe02d543879d894815872fe6fd26df8c1cf43f3f0aa686f4f29070754d".freeze
  TEMPLATE_TAGLINES = [ "Sitio oficial", "Official site" ].freeze
  TEMPLATE_README = [ "starter template", "## What is this" ].freeze
  SHARE_IMAGE = "public/#{MetaTagsHelper::SHARE_IMAGE}".freeze

  def initialize(root: Rails.root, taglines: I18n.available_locales.index_with { |locale| I18n.t("app_tagline", locale:) })
    @root = Pathname.new(root)
    @taglines = taglines
  end

  def template?
    @root.join("lib/template").exist? || ENV["TEMPLATE_SMOKE"].present?
  end

  def problems
    { **icon_problems, **tagline_problems, "README.md" => readme_problem, SHARE_IMAGE => share_image_problem&.then { "#{it}: run bin/share-image" } }.compact
  end

  private

  def icon_problems
    TEMPLATE_ICONS.select { |path, digest| fingerprint(path) == digest }
      .transform_values { "is the template's icon: replace it with the app's own" }
  end

  def tagline_problems
    @taglines.select { |_locale, tagline| TEMPLATE_TAGLINES.include?(tagline) }
      .to_h { |locale, tagline| [ "app_tagline.#{locale}", "is the template's \"#{tagline}\": write what the business does in config/locales/#{locale}.yml" ] }
  end

  def readme_problem
    readme = @root.join("README.md")
    return "is missing: write one for this app" unless readme.file?

    content = readme.read
    "still describes the template: rewrite it for this app" if TEMPLATE_README.any? { |marker| content.include?(marker) }
  end

  def share_image_problem
    image = @root.join(SHARE_IMAGE)
    return "is missing" unless image.file?

    data = image.binread
    return "is the template's photo" if Digest::SHA256.hexdigest(data) == TEMPLATE_SHARE_IMAGE
    return "is not a PNG" unless data.start_with?("\x89PNG\r\n\x1A\n".b)

    size = data.unpack("@16NN")
    return "is #{size.join("×")}, not #{MetaTagsHelper::SHARE_IMAGE_SIZE.join("×")}" unless size == MetaTagsHelper::SHARE_IMAGE_SIZE

    "weighs #{data.bytesize / 1.kilobyte} KB, over #{MetaTagsHelper::SHARE_IMAGE_MAX_BYTES / 1.kilobyte} KB" if data.bytesize > MetaTagsHelper::SHARE_IMAGE_MAX_BYTES
  end

  def fingerprint(path)
    file = @root.join(path)
    Digest::SHA256.file(file).hexdigest if file.file?
  end
end
