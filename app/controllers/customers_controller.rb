class CustomersController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_admin!

  # GET /customers
  def index
    customers = User.where(role: "customer")

    render json: customers.as_json(
      only: [ :id, :name, :username, :email, :role, :is_active ]
    ), status: :ok
  end
end
