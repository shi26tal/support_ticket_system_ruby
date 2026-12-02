class AuthController < ApplicationController
  def create
    user = User.find_by(email: params[:email])

    #  &. = It prevents an error if no user is found.
    if user&.authenticate(params[:password])
      # unless means if the condition is false.
      if user.is_active? == false
        return render json: {
            error: "Your account has been deactivated"
          }, status: :unauthorized
      end

      token = JsonWebToken.encode({ user_id: user.id })

      render json: {
        message: "Login successful",
        token: token,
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
end



# This controller will handle login and logout for all three roles.
# User sends email and password. We find the user using their email. We verify the password using authenticate. We check whether is_active is true.
# If both checks pass, we generate a JWT. We return the token to the user.

# render → Sends the response.
# return → Stops the method from executing further.
