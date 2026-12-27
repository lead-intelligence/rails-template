module OwnerTestHelper
  def as_owner
    User.define_method(:owner?) { true }
    yield
  ensure
    User.remove_method(:owner?)
  end
end
