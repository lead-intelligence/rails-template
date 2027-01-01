class LooksController < ApplicationController
  allow_unauthenticated_access

  def show
    file = Look.current&.file(params[:file])
    file ? send_data(file, filename: params[:file], disposition: :inline) : head(:not_found)
  end
end
