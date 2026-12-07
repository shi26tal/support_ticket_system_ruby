class TicketsController < ApplicationController
  # ko ho timi bhanera yesley thaha hunxa
  before_action :authenticate_user!

  # GET /tickets
  def index
    if current_user.admin?
      tickets = Ticket.all
      # This generates a database query that retrieves only tickets belonging to the logged-in customer.
      # current_user.id comes from verifying the JWT token and finding the user in the database. It ensures that users can only see their own tickets.
    elsif current_user.agent?
      tickets = Ticket.where(assigned_to_id: current_user.id)
    else
      tickets = Ticket.where(customer_id: current_user.id)
    end

    render json: tickets, status: :ok
  end

  # POST /tickets
  def create
    # create a new ticket using the strong parameters defined in ticket_params. This ensures that only the allowed attributes (subject, description, category_id) are used to create the ticket.
    ticket = Ticket.new(ticket_params)

    # check the category_id is valid or not. If not valid return error and is_active is true or not. If not active return error
    category = Category.find_by(id: ticket.category_id, is_active: true)

    if category.nil?
      return render json: {
        errors: [ "Category not found or inactive" ]
      }, status: :unprocessable_entity
    end

    # assign the ticket to current user
    # current_user is set by the authenticate_user! method, which decodes the JWT token and finds the corresponding user in the database. This ensures that the ticket is associated with the user who is currently logged in.
    ticket.customer = current_user

    if ticket.save

      # We first need a successfully created ticket. Then the service checks eligible agents and assigns one.
      # If no eligible agent exists, the ticket will still be created successfully with assigned_to_id: nil.
      TicketAssignmentService.new(ticket).assign

      render json: ticket, status: :created
    else
      render json: {
        errors: ticket.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # strong parameters
  private
    def ticket_params
      params.expect(
        ticket: [
          :subject,
          :description,
          :category_id
        ]
      )
    end
end
