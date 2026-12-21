class ApplicationController < ActionController::API
  # cookies
  include ActionController::Cookies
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

    # it checks whether a database record exists with the same jti as the token.
    # JwtDenylist is the table or model that store the revoked tokens. If a record exists, it means the token has been revoked and is no longer valid.
    # tyo database ma hamiley deko token ko jti xa bhaney its revoked and we return an error.
    if JwtDenylist.exists?(jti: decoded[:jti])
      return render json: {
        error: "Token has been revoked"
      }, status: :unauthorized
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

  # authorize the role of the user

  def authorize_admin!
    # if current_user.role != "admin"
    # if current_user.admin hoina bhaney run this code
    unless current_user.admin?
      render json: {
        error: "You are not authorized"
      }, status: :forbidden
    end
  end

  def authorize_agent!
    unless current_user.agent?
      render json: {
        error: "You are not authorized"
      }, status: :forbidden
    end
  end

  def authorize_customer!
    unless current_user.customer?
      render json: {
        error: "You are not authorized"
      }, status: :forbidden
    end
  end
end
