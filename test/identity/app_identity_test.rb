require "test_helper"

class AppIdentityTest < ActiveSupport::TestCase
  test "the app has its own icon, tagline, readme and share image" do
    identity = AppIdentity.new
    skip "The template keeps its own identity: an app born from it brings its own." if identity.template?

    problems = identity.problems.map { |path, problem| "  #{path} #{problem}" }
    assert problems.empty?, "This app still has the template's identity. Fix each point, then run bin/ci again:\n#{problems.join("\n")}"
  end
end
