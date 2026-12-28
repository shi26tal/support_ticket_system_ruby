class MessagesController < ApplicationController
  # ko ho timi bhanera yesley thaha hunxa
  before_action :authenticate_user!

  # ticket_messages GET    /tickets/:ticket_id/messages(.:format)      messages#index
  def index
    # find the ticket
    ticket = Ticket.find_by(id: params[:ticket_id])

    # ticket xa ki nai check garxa
    if ticket.nil?
      return render json: {
        errors: [ "Ticket not found" ]
      }, status: :not_found
    end

    # Check whether the user can access this ticket
    unless can_access_ticket?(ticket)
      return render json: {
        errors: [ "You are not authorized to view these messages" ]
      }, status: :forbidden
    end

    # fetch its messages
    messages = ticket.messages.includes(:user).order(:created_at)

    # return json
    render json: {
      messages: messages.as_json(
        include: {
          user: {
            only: [ :id, :name, :username, :role ]
          }
        }
      )
    }, status: :ok
  end
  # POST   /tickets/:ticket_id/messages(.:format)                 messages#create
  def create
    # find the ticket using ticket id
    ticket = Ticket.find_by(id: params[:ticket_id])

    # check if ticket cha ki nai
    if ticket.nil?
      return render json: {
        errors: [ "Ticket not found" ]
      }, status: :not_found
    end


    unless can_access_ticket?(ticket)
      return render json: {
        errors: [ "You are not authorized to send messages" ]
      }, status: :forbidden
    end

    # prevent messages on closed tickets
    if ticket.closed?
      return render json: {
        errors: [ "Cannot send messages to a closed ticket" ]
      }, status: :unprocessable_entity
    end

    # create the message
    message = ticket.messages.new(
      body: params.expect(:body),
      user: current_user
    )

    # then save it
    if message.save
      render json: {
        message: message
      }, status: :created
    else
      render json: {
        errors: message.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  # admin bhayo or
  # current user customer and usko ticket ko customer id ra current user id same xa bhaney or
  # current user agent and usko ticket ko assigned id ra current user id same xa bhaney
  # its or honita so because satisfying any one of these conditions grants access.
  def can_access_ticket?(ticket)
    current_user.admin? ||
      (current_user.customer? && ticket.customer_id == current_user.id) ||
      (current_user.agent? && ticket.assigned_to_id == current_user.id)
  end
end
