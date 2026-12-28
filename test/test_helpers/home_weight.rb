class HomeWeight
  BUDGET = 1_600.kilobytes
  BUDGET_REASON = "Lighthouse's total-byte-weight budget: a heavy page costs phone users data and loads slowly".freeze
  COUNTED_TYPES = %w[Document Stylesheet Script Font Image].freeze
  GZIPPED = %r{\Atext/|javascript|json|xml}
  Download = Data.define(:path, :type, :bytes)

  IMAGES = <<~JS.freeze
    (function () {
      var images = Array.from(document.images);
      var name = function (image) { return image.currentSrc || image.src; };
      var shown = function (image) {
        var box = image.getBoundingClientRect();
        var width = Math.min(box.right, window.innerWidth) - Math.max(box.left, 0);
        var height = Math.min(box.bottom, window.innerHeight) - Math.max(box.top, 0);
        return width > 0 && height > 0 ? width * height : 0;
      };
      var main = images.filter(shown).sort(function (a, b) { return shown(b) - shown(a); })[0];
      return {
        unsized: images.filter(function (image) { return !image.hasAttribute("width") || !image.hasAttribute("height"); }).map(name),
        lazyMain: main && main.loading === "lazy" ? name(main) : null
      };
    })()
  JS

  attr_reader :downloads

  def initialize(session)
    @session = session
  end

  def load(path)
    @session.current_window.resize_to(AccessibilityHelper::PHONE_WIDTH, 844)
    network = @session.driver.current_page.network
    network.cache = false
    @session.visit(path)
    network.wait_idle
    @downloads = network.traffic.filter_map { |exchange| download(exchange.response) }
  end

  def total
    downloads.sum(&:bytes)
  end

  def images
    @session.evaluate_script(IMAGES)
  end

  def message
    heaviest = downloads.max_by(5, &:bytes).map { |download| "  #{kilobytes(download.bytes)}  #{download.path}" }
    <<~MESSAGE
      The home downloads #{kilobytes(total)}, over the #{kilobytes(BUDGET)} of #{BUDGET_REASON}.
      Its heaviest files, with text counted gzipped as Thruster serves it:
      #{heaviest.join("\n")}
      Resize each photo to the largest size the page shows it at, and save it as WebP (an Active Storage variant does both).
      Give the photos below the first screen loading="lazy". Remove a font, script or stylesheet the home does not use.
    MESSAGE
  end

  private

  def download(response)
    return unless response && COUNTED_TYPES.include?(response.resource_type) && response.url.start_with?("http")

    bytes = response.content_type.to_s.match?(GZIPPED) ? ActiveSupport::Gzip.compress(response.body.to_s).bytesize : response.body_size.to_i
    Download.new(path: response.url.delete_prefix(@session.server.base_url), type: response.resource_type, bytes:)
  end

  def kilobytes(bytes)
    "#{ActiveSupport::NumberHelper.number_to_delimited(bytes / 1.kilobyte, locale: :en)} KB"
  end
end
