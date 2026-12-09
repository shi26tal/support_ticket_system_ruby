class AgentsController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_admin!

  # yoh sab admin ley matra garna milxa

  # GET /agents
  def index
    agents = User.where(role: "agent")

    render json: agents.as_json(
      only: [ :id, :name, :username, :email, :role, :is_active ],
      include: {
        categories: { only: [ :id, :name ] }
      }
    ), status: :ok
  end

  # POST /agents
  def create
    agent = User.new(agent_params)

    # set role to agent
    agent.role = "agent"

    if agent.save
      render json: agent.as_json(
        only: [ :id, :name, :username, :email, :role, :is_active ]
      ), status: :created
    else
      render json: {
        errors: agent.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # POST /agents/:id/assign_categories
  def assign_categories
    agent = User.find_by(id: params[:id])

    # checks whether the agent exists and has the role of "agent". If either condition fails, it returns a 404 Not Found response with an error message.
    # !agent.agent? bhannu ra agent.role != "agent" bhannu same ho
    if agent.nil? || !agent.agent?
      return render json: {
        errors: "agent not found"
      }, status: :not_found
    end

    # postman ma category_ids: [1, 2, 3] pathauna parxa. Array of category ids tyo category_params method le expect garxa. Yo method le tyo array lai return garxa.
    category_ids = category_params

    # find the categories that are active and exist in the database.
    # this filter the category_ids array to only include valid and active categories.
    categories = Category.where(id: category_ids, is_active: true)

    # validation gareko
    if categories.count != category_ids.uniq.count
      return render json: {
        errors: "One or more categories are invalid"
      }, status: :unprocessable_entity
    end


    # filter out the categories that are already assigned to the agent. This prevents duplicate assignments.
    # agent.categories.exists?(id: category.id) le check garxa whether the category is already assigned to the agent or not. If it is already assigned, it will be rejected from the new_categories array.
    # reject - returns the items in the enumerable which does not satisfies the given condition in the block
    new_categories = categories.reject do |category|
      agent.categories.exists?(id: category.id)
    end

   # assign the categories to the agent. This will create entries in the agent_categories join table.
   # agent.categories << categories le agent_categories table ma entry garxa. Yo automatically handle garxa because of the has_many :through association defined in the User and Category models.
   agent.categories << new_categories

    render json: {
      message: "Categories assigned successfully",
      agent: agent.as_json(only: [ :id, :name, :username ]),
      categories: agent.categories.as_json(only: [ :id, :name ])
    }, status: :ok
  end

# PATCH /agents/:id


# PATCH /agents/:id
def update
  agent = User.find_by(id: params[:id])

  if agent.nil? || !agent.agent?
    return render json: { errors: "Agent not found" },
                  status: :not_found
  end

  was_active = agent.is_active?

  User.transaction do
    agent.update!(params.expect(agent: [ :is_active ]))

    # Reassign unfinished tickets when an active agent is deactivated
    if was_active && !agent.is_active?
      unfinished_tickets = agent.assigned_tickets.where(
        status: [ :open, :in_progress, :pending ]
      )

      unfinished_tickets.each do |ticket|
        TicketAssignmentService.new(ticket).assign
      end
    end
  end

  render json: {
    message: "Agent updated successfully",
    agent: agent.as_json(
      only: [ :id, :name, :username, :role, :is_active ]
    )
  }, status: :ok

rescue ActiveRecord::RecordInvalid => e
  render json: {
    errors: e.record.errors.full_messages
  }, status: :unprocessable_entity
end


  private
  def agent_params
    params.expect(
      agent: [
        :name,
        :username,
        :email,
        :password
      ]
    )
  end

  # Because category_ids is an array, not a single value.
  # this hold category_ids: [] → An array of category IDs.
  def category_params
    params.expect(
      category_ids: []
    )
  end
end
