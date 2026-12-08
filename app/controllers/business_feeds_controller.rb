class BusinessFeedsController < ActionController::API
  include WatcherAuthentication

  def show
    render json: BusinessMetrics.feed
  end
end
