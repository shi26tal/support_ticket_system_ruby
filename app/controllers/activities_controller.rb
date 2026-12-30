class ActivitiesController < ApplicationController
  before_action :authenticate_user!

  def index
    tickets = accessible_tickets

    activities = []

    # Ticket creation and resolution activities.
    tickets.each do |ticket|
      if current_user.customer? || current_user.admin?
        activities << {
          id: "ticket-created-#{ticket.id}",
          type: "ticket_created",
          title: "New ticket created",
          ticket_id: ticket.id,
          ticket_subject: ticket.subject,
          description: "Your support request has been submitted.",
          created_at: ticket.created_at
        }
      end

      if ticket.resolved_at.present?
        activities << {
          id: "ticket-resolved-#{ticket.id}",
          type: "ticket_resolved",
          title: "Ticket marked as resolved",
          ticket_id: ticket.id,
          ticket_subject: ticket.subject,
          description: "Your ticket has been resolved.",
          created_at: ticket.resolved_at
        }
      end
    end

    # Message activities.
    messages = Message.includes(:user)
                      .where(ticket_id: tickets.select(:id))
                      .order(created_at: :desc)

    messages.each do |message|
      next if current_user.customer? && !message.user.agent?

      title =
        if current_user.customer?
          "Agent replied to your ticket"
        elsif message.user.id == current_user.id
          "You replied to a ticket"
        elsif message.user.customer?
          "Customer replied to a ticket"
        else
          "#{message.user.name} sent a message"
        end

      activities << {
        id: "message-#{message.id}",
        type: "message",
        title: title,
        ticket_id: message.ticket_id,
        ticket_subject: message.ticket.subject,
        description: message.body,
        created_at: message.created_at,
        sender_name: message.user.name
      }
    end

    activities = activities.sort_by { |activity| activity[:created_at] }.reverse

    render json: { activities: activities.first(10) }, status: :ok
  end

  private

  def accessible_tickets
    if current_user.admin?
      Ticket.all
    elsif current_user.agent?
      Ticket.where(assigned_to_id: current_user.id)
    else
      Ticket.where(customer_id: current_user.id)
    end
  end
end
