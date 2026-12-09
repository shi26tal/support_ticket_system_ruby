class TicketAssignmentService
  # initialize is a Ruby constructor. It runs when we create a new instance of the class.\
  # yoh class ley ticket parameter linxa bhaneko
  def initialize(ticket)
    @ticket = ticket
  end

  # get the category with this ticket and gets the agent assign to that category through agent_categories and filter out the non agent role and inactive agent

  def eligible_agents
    @ticket.category.agents.where(
      role: :agent,
      is_active: true
    )
  end

  # It returns the number of unfinished tickets assigned to that agent.
  def workload_for(agent)
    Ticket.where(
      assigned_to_id: agent.id,
      status: [ :open, :in_progress, :pending ]
    ).count
  end

  # least busy kun agent xa khojxa - It returns the agent with the smallest workload.
  def least_busy_agent
    eligible_agents.min_by do |agent|
      workload_for(agent)
    end
  end

  # assign the ticket to least busy agent
  def assign
    agent = least_busy_agent

    # return if agent.nil?
    # If an eligible agent exists, their ID is saved. If no eligible agent exists, assigned_to_id becomes nil. The ticket's status remains unchanged.

    # update! raises an exception if the update fails
    @ticket.update!(assigned_to: agent)
  end
end






# Receive a ticket.
# Find active agents assigned to that ticket's category.
# Calculate their unfinished-ticket workloads.
# Select the least busy agent.
# Assign the ticket to that agent.
