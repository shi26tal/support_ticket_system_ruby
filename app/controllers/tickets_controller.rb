class TicketsController < ApplicationController
  # ko ho timi bhanera yesley thaha hunxa
  before_action :authenticate_user!

  # GET /tickets
  # def index
  #   if current_user.admin?
  #     tickets = Ticket.all
  #     # This generates a database query that retrieves only tickets belonging to the logged-in customer.
  #     # current_user.id comes from verifying the JWT token and finding the user in the database. It ensures that users can only see their own tickets.
  #   elsif current_user.agent?
  #     tickets = Ticket.where(assigned_to_id: current_user.id)
  #   else
  #     tickets = Ticket.where(customer_id: current_user.id)
  #   end

  #   render json: tickets, status: :ok
  # end


  # GET /tickets

  def index
    if current_user.admin?
      tickets = Ticket.includes(:assigned_to, :category, :customer).all

    elsif current_user.agent?
      tickets = Ticket.includes(:assigned_to, :category, :customer).where(
        assigned_to_id: current_user.id
      )

    else
      tickets = Ticket.includes(:assigned_to, :category, :customer).where(
        customer_id: current_user.id
      )
    end

    render json: tickets.as_json(
      include: {
        assigned_to: {
          only: [ :id, :name, :username ]
        },
        category: {
          only: [ :id, :name ]
        },
        customer: {
          only: [ :id, :name, :username ]
        }
      }
    ), status: :ok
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

  # PATCH /tickets/:id
  def update
    # Find the ticket.
    ticket = Ticket.find_by(id: params[:id])

    # Check whether the ticket exists.
    if ticket.nil?
      return render json: {
        errors: [ "Ticket not found" ]
      }, status: :not_found
    end

    # Check user permissions.
    # If the logged-in user is an agent, we check whether the ticket belongs to them.
    if current_user.agent?
      unless ticket.assigned_to_id == current_user.id
        return render json: {
          errors: [ "You can only update tickets assigned to you" ]
        }, status: :forbidden
      end
      # If the user isn't an agent or an admin, they are not allowed to update the ticket. This blocks customers.
    elsif !current_user.admin?
      return render json: {
        errors: [ "You are not authorized to update tickets" ]
      }, status: :forbidden
    end

    # Extract the requested status.
    new_status = params.expect(ticket: [ :status ])[:status]

    # Check whether the status exists.
    # Ticket.statuses gives us the available enum mappings.
    unless Ticket.statuses.key?(new_status)
      return render json: {
        errors: [ "Invalid ticket status" ]
      }, status: :unprocessable_entity
    end

    # Check whether the transition is allowed.
    unless ticket.can_transition_to?(new_status)
      return render json: {
        errors: [ "Cannot change status from #{ticket.status} to #{new_status}" ]
      }, status: :unprocessable_entity
    end

    # Update the database.
    # Return the response.
    if ticket.update(status: new_status)
      render json: {
        message: "Ticket status updated successfully",
        ticket: ticket.as_json(
          include: {
            assigned_to: {
              only: [ :id, :name, :username ]
            }
          }
        )
      }, status: :ok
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
