class CategoriesController < ApplicationController
  before_action :authenticate_user!
  # checks whether that user has the ADMIN role.
  before_action :authorize_admin!, only: [ :create, :update ]

  # GET /categories
  def index
    if current_user.admin?
      categories = Category.all
    elsif current_user.agent?
      # agent can see only those categories which are assigned to them
      # distinct is used to avoid duplicate categories if an agent is assigned to the same category multiple times in agent_categories table
      categories = Category.joins(:agent_categories).where(agent_categories: { agent_id: current_user.id }).distinct
    else
      # customer can see all categories
      categories = Category.where(is_active: true)
    end

    render json: categories, status: :ok
  end

  # category should be created by admin only so authorize_admin! is used
  def create
    category = Category.new(category_params)

    if category.save
      render json: category, status: :created
    else
      render json: {
        errors: category.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # update category should be done by admin only so authorize_admin! is used
  # PATCH /categories/:id
  def update
    category = Category.find_by(id: params[:id])

    if category.nil?
      render json: {
        errors: "Category not found"
      }, status: :not_found
    end

    if category.update(category_params)
      render json: category, status: :ok
    else
      render json: {
        errors: category.errors.full_messages
      }, status: :unprocessable_entity
    end
  end


  private
  def category_params
    params.expect(
      category: [
        :name,
        :is_active
      ]
    )
  end
end
