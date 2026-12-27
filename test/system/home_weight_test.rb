require "application_system_test_case"

class HomeWeightTest < ApplicationSystemTestCase
  test "the home downloads less than Lighthouse's budget, and its images keep their place" do
    skip "The template's home is almost empty: each app born from it measures its own." if AppIdentity.new.template?

    weight = HomeWeight.new(page)
    weight.load(root_path)
    assert weight.total <= HomeWeight::BUDGET, weight.message

    images = weight.images
    assert_empty images["unsized"], "These images on the home have no width or height, so the page jumps when they load. Give each <img> its width and height attributes"
    assert_nil images["lazyMain"], "The home's main image has loading=\"lazy\", so the browser loads it last. Remove loading=\"lazy\" from it"
  end
end
