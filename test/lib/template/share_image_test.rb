require "test_helper"
require "open3"
require "tmpdir"

class Template::ShareImageTest < ActiveSupport::TestCase
  test "bin/share-image saves the home in the light theme as a 1200 by 630 photo light enough to share" do
    Dir.mktmpdir do |dir|
      output = File.join(dir, "og-image.png")

      _stdout, stderr, status = Open3.capture3({ "RAILS_ENV" => "test" }, Rails.root.join("bin/share-image").to_s, output)

      assert status.success?, stderr
      photo = Vips::Image.new_from_file(output)
      assert_equal MetaTagsHelper::SHARE_IMAGE_SIZE, [ photo.width, photo.height ]
      assert_operator File.size(output), :<=, MetaTagsHelper::SHARE_IMAGE_MAX_BYTES
      assert_operator photo.colourspace(:b_w).avg, :>, 200
    end
  end
end
