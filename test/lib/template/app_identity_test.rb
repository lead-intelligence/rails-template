require "test_helper"
require "tmpdir"

class Template::AppIdentityTest < ActiveSupport::TestCase
  OWN_TAGLINES = { es: "Pan de masa madre", en: "Sourdough bread" }.freeze
  WIDTH, HEIGHT = MetaTagsHelper::SHARE_IMAGE_SIZE

  test "the template is caught on every point, so the fingerprints of its own files are up to date" do
    problems = AppIdentity.new.problems

    assert_equal %w[README.md app_tagline.en app_tagline.es public/icon.png public/icon.svg public/og-image.png], problems.keys.sort
    assert_includes problems.fetch("public/og-image.png"), "template's"
  end

  test "an app with its own icon, tagline, readme and share image passes, with no svg icon" do
    in_app_tree do |dir|
      assert_empty AppIdentity.new(root: dir, taglines: OWN_TAGLINES).problems
    end
  end

  test "a tagline the template left in one language is caught" do
    in_app_tree do |dir|
      problems = AppIdentity.new(root: dir, taglines: OWN_TAGLINES.merge(en: "Official site")).problems

      assert_equal %w[app_tagline.en], problems.keys
    end
  end

  test "a missing readme is caught" do
    in_app_tree do |dir|
      File.delete(File.join(dir, "README.md"))

      assert_equal({ "README.md" => "is missing: write one for this app" }, AppIdentity.new(root: dir, taglines: OWN_TAGLINES).problems)
    end
  end

  test "a share image that is missing, not a png, the wrong size or too heavy is caught" do
    noise = 3.times.map { Vips::Image.gaussnoise(WIDTH, HEIGHT, sigma: 60).cast(:uchar) }
    {
      nil => "missing",
      "a photo" => "PNG",
      Vips::Image.black(WIDTH, HEIGHT - 30).pngsave_buffer => "#{WIDTH}×#{HEIGHT - 30}",
      noise.first.bandjoin(noise.drop(1)).pngsave_buffer => "KB"
    }.each do |image, problem|
      in_app_tree(share_image: image) do |dir|
        assert_includes AppIdentity.new(root: dir, taglines: OWN_TAGLINES).problems.fetch("public/og-image.png"), problem
      end
    end
  end

  test "a renamed app still has the template's readme until it rewrites it" do
    in_app_tree do |dir|
      %w[README.md CLAUDE.md config/ci.rb].each { |path| FileUtils.cp(Rails.root.join(path), File.join(dir, path)) }
      Template::Cleanup.new(root: dir, app_name: "Demo").run

      assert_equal %w[README.md], AppIdentity.new(root: dir, taglines: OWN_TAGLINES).problems.keys
    end
  end

  test "the checks wait while the app is the template, or its renamed copy in the smoke run" do
    in_app_tree do |dir|
      assert AppIdentity.new.template?
      assert_not AppIdentity.new(root: dir).template?

      ENV["TEMPLATE_SMOKE"] = "1"
      assert AppIdentity.new(root: dir).template?
    ensure
      ENV.delete("TEMPLATE_SMOKE")
    end
  end

  private

  def in_app_tree(share_image: Vips::Image.black(WIDTH, HEIGHT).pngsave_buffer)
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "public"))
      FileUtils.mkdir_p(File.join(dir, "config"))
      File.binwrite(File.join(dir, "public/icon.png"), Vips::Image.black(512, 512).pngsave_buffer)
      File.write(File.join(dir, "README.md"), "# Bakery\n\nThe bakery's shop and its orders.\n")
      File.binwrite(File.join(dir, "public/og-image.png"), share_image) if share_image
      yield dir
    end
  end
end
