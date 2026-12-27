module Admin
  class SocialLinksController < ApplicationController
    include SuperadminAuthentication

    allow_unauthenticated_access
    before_action :set_social_links

    def edit
    end

    def update
      if @social_links.update(params.expect(social_links: SocialLinks::NETWORKS.keys))
        redirect_to edit_admin_social_links_path, notice: t(".notice")
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_social_links
      @social_links = SocialLinks.current
    end
  end
end
