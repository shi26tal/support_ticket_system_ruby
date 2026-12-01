class UsersController < ApplicationController
  # to register the customer
  def create
    user = User.new(user_params)

    if user.save
      render json: {
        message: "User registered successfully",
        user: user.as_json(
        only: [ :id, :name, :username, :email, :role ]
      )
      }, status: :created
    else
      render json: {
        errors: user.errors.full_messages
      }, status: :unprocessable_entity
    end
  end


  # so that no one can send role=admin
  # cause by default role is customer and agent account is created by admin and admin acc gets seed
  private
  def user_params
    params.expect(
      user: [
        :name,
        :username,
        :email,
        :password,
        :password_confirmation
      ]
    )
  end
end
