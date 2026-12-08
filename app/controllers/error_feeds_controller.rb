class ErrorFeedsController < ActionController::API
  include WatcherAuthentication

  def show
    since = Integer(params.fetch(:since, 0).to_s, 10, exception: false)
    return head :bad_request if since.nil? || since.negative?

    render json: ErrorFeed.new(since: since).page
  end
end
