class SocialLinksController < ApplicationController
  include SuperadminAuthentication

  allow_unauthenticated_access
  skip_before_action :authenticate_superadmin!, if: :authenticated?
  before_action :set_social_links

  def edit
  end

  def update
    if @social_links.update(params.expect(social_links: SocialLinks::NETWORKS.keys))
      redirect_to edit_social_links_path, notice: t(".notice")
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_social_links
    @social_links = authorize(SocialLinks.current)
  end

  def pundit_user
    super || :superadmin
  end
end
