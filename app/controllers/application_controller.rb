class ApplicationController < ActionController::API
  # It creates a method that lets us read an instance variable. @current_user objeect
  attr_reader :current_user
  # ! = It will stop the request if authentication fails.
  def authenticate_user!
    # Read the Authorization header - request.header = reads the http header sent by user
    # & this prevent error when header is missing
    token = request.headers["Authorization"]&.split(" ")&.last

    # check if token is present, if not return error
    if token.present? == false
      return render json: { error: "Authentication token missing" }, status: :unauthorized
    end

    decoded = JsonWebToken.decode(token)

    # check if decoded is nil, if yes return error
    if decoded.nil?
      return render json: { error: "Invalid or expired token" }, status: :unauthorized
    end

    # find the user using the decoded user_id and set it to @current_user
    @current_user = User.find_by(id: decoded[:user_id])

    # check if user exist in database or not
    if @current_user.nil?
      return render json: { error: "User not found" }, status: :not_found
    end

    # check if user is active or not
    if @current_user.is_active? == false
      render json: { error: "Your account has been deactivated" }, status: :unauthorized
    end
  end
end
