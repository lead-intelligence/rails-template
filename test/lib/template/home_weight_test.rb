require "test_helper"
require "capybara/cuprite"

class Template::HomeWeightTest < ActiveSupport::TestCase
  LAZY_MAIN_AND_UNSIZED = <<~JS.freeze
    document.body.insertAdjacentHTML("afterbegin", '<img src="/icon.svg" alt="" width="390" height="600" loading="lazy"><img src="/icon.png" alt="">');
  JS

  setup do
    Capybara.server = :puma, { Silent: true }
    Capybara.register_driver(:home_weight) do |app|
      Capybara::Cuprite::Driver.new(app, browser_options: { "no-sandbox": nil, "disable-dev-shm-usage": nil })
    end
    @session = Capybara::Session.new(:home_weight, Rails.application)
    @weight = HomeWeight.new(@session)
  end

  teardown { @session.quit }

  test "the measure counts the home, its styles and scripts, each with its size, and finds unsized and lazy main images" do
    @weight.load("/")

    assert_includes @weight.downloads.map(&:path), "/"
    assert_equal %w[Document Script Stylesheet], @weight.downloads.map(&:type).uniq.sort
    assert @weight.downloads.all? { |download| download.bytes.positive? }
    assert_operator @weight.total, :<=, HomeWeight::BUDGET

    @session.execute_script(LAZY_MAIN_AND_UNSIZED)
    assert_equal({ "unsized" => [ "#{@session.server.base_url}/icon.png" ], "lazyMain" => "#{@session.server.base_url}/icon.svg" }, @weight.images)
  end

  test "a photo counts as its file, with no headers" do
    @weight.load("/icon.png")

    assert_equal [ Rails.public_path.join("icon.png").size ], @weight.downloads.map(&:bytes)
  end
end
