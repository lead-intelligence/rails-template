class SocialLinksPolicy < ApplicationPolicy
  def update?
    user == :superadmin || user.try(:owner?) || user.try(:role) == "owner"
  end
end
