module MetaTagsHelper
  SHARE_IMAGE = "og-image.png"
  SHARE_IMAGE_SIZE = [ 1200, 630 ].freeze
  SHARE_IMAGE_MAX_BYTES = 300.kilobytes

  def default_meta_tags
    image = Rails.public_path.join(SHARE_IMAGE).file? ? SHARE_IMAGE : "icon.png"
    large = image == SHARE_IMAGE || meta_tags[:og]&.key?(:image)
    {
      site: t("app_name"),
      reverse: true,
      description: t("app_tagline"),
      canonical: request.base_url + request.path,
      og: {
        title: :full_title,
        description: :description,
        url: :canonical,
        site_name: t("app_name"),
        locale: t("og_locale"),
        image: { _: image_url("/#{image}"), alt: t("app_name") }
      },
      twitter: { card: large ? "summary_large_image" : "summary" }
    }
  end
end
