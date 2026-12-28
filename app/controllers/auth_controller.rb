class AuthController < ApplicationController
  def create
    user = User.find_by(email: params[:email])

    if user&.authenticate(params[:password])
      if user.is_active? == false
        return render json: {
          error: "Your account has been deactivated"
        }, status: :unauthorized
      end

      remember_me = ActiveModel::Type::Boolean.new.cast(
        params[:remember_me]
      )

      refresh_lifetime = remember_me ? 30.days : 12.hours

      refresh_session = RefreshTokenService.issue(
        user,
        expires_in: refresh_lifetime
      )

      access_token = JsonWebToken.encode(
        { user_id: user.id }
      )

      cookies[:refresh_token] = {
        value: refresh_session[:token],
        httponly: true,
        secure: Rails.env.production?,
        same_site: :lax,
        path: "/",
        expires: refresh_lifetime.from_now
      }

      render json: {
        message: "Login successful",
        access_token: access_token,
        user: user.as_json(
          only: [ :id, :name, :username, :email, :role ]
        )
      }, status: :ok

    else
      render json: {
        error: "Invalid credentials"
      }, status: :unauthorized
    end
  end

  def refresh
    raw_token = cookies[:refresh_token]

    if raw_token.blank?
      return render json: {
        error: "Refresh token missing"
      }, status: :unauthorized
    end

    refresh_session = RefreshTokenService.rotate(raw_token)

    unless refresh_session[:status] == :success
      cookies.delete(:refresh_token, path: "/")

      return render json: {
        error: "Refresh session expired or invalid. Please log in again."
      }, status: :unauthorized
    end

    new_refresh_token = refresh_session[:token]
    refresh_record = refresh_session[:record]
    user = refresh_record.user

    if user.is_active? == false
      RefreshTokenService.revoke(new_refresh_token)
      cookies.delete(:refresh_token, path: "/")

      return render json: {
        error: "Your account has been deactivated"
      }, status: :unauthorized
    end

    access_token = JsonWebToken.encode(
      { user_id: user.id }
    )

    cookies[:refresh_token] = {
      value: new_refresh_token,
      httponly: true,
      secure: Rails.env.production?,
      same_site: :lax,
      path: "/",
      expires: refresh_record.expires_at
    }

    render json: {
      message: "Token refreshed successfully",
      access_token: access_token,
      user: user.as_json(
        only: [ :id, :name, :username, :email, :role ]
      )
    }, status: :ok
  end

  def destroy
    token = request.headers["Authorization"]&.split(" ")&.last

    if token.present? == false
      return render json: { error: "Authentication token missing" }, status: :unauthorized
    end

    decoded = JsonWebToken.decode(token)

    if decoded.nil?
      return render json: { error: "Invalid or expired token" }, status: :unauthorized
    end

    # If the jti doesn't exist, Rails creates a record and saves its expiry.
    # If the jti already exists, Rails finds the existing record instead of creating a duplicate.

    JwtDenylist.create_or_find_by!(
      jti: decoded[:jti]
    ) do |denylist|
      denylist.exp = Time.at(decoded[:exp])
    end

  # Revoke the refresh-token family.
  RefreshTokenService.revoke(cookies[:refresh_token])

  # Delete the refresh cookie from the browser.
  cookies.delete(
    :refresh_token,
    path: "/",
    secure: Rails.env.production?,
    same_site: :lax
  )

    render json: {
      message: "Logout successful"
    }, status: :ok
  end
end

# time.at = Converts Unix timestamp into Ruby Time

# This controller will handle login and logout for all three roles.
# User sends email and password. We find the user using their email. We verify the password using authenticate. We check whether is_active is true.
# If both checks pass, we generate a JWT. We return the token to the user.

# render → Sends the response.
# return → Stops the method from executing further.
