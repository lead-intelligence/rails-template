class LiveDemosController < ApplicationController
  allow_unauthenticated_access

  def show
    @demo = LiveDemo.find_available(params[:id], lookup_context) || raise(ActiveRecord::RecordNotFound)
  end
end
