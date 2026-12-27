require "test_helper"

class SocialLinksPolicyTest < ActiveSupport::TestCase
  test "the admin may edit the social links" do
    assert SocialLinksPolicy.new(:superadmin, SocialLinks.current).edit?
  end

  test "the owner may edit the social links, by a yes-or-no owner column or by an owner role" do
    by_column = users(:one)
    by_column.define_singleton_method(:owner?) { true }
    by_role = users(:two)
    by_role.define_singleton_method(:role) { "owner" }

    assert SocialLinksPolicy.new(by_column, SocialLinks).update?
    assert SocialLinksPolicy.new(by_role, SocialLinks).update?
  end

  test "anybody else may not" do
    staff = users(:two)
    staff.define_singleton_method(:owner?) { false }
    staff.define_singleton_method(:role) { "staff" }

    assert_not SocialLinksPolicy.new(users(:one), SocialLinks).update?
    assert_not SocialLinksPolicy.new(staff, SocialLinks).update?
    assert_not SocialLinksPolicy.new(nil, SocialLinks).update?
  end
end
