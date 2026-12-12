class Ticket < ApplicationRecord
  belongs_to :customer, class_name: "User"
  belongs_to :assigned_to, class_name: "User", optional: true
  belongs_to :category

  has_many :messages, dependent: :destroy
  # This means when a ticket is deleted, its associated messages are also deleted. Rails destroys each message and runs its callbacks.

  enum :status, {
    open: "OPEN",
    in_progress: "IN_PROGRESS",
    pending: "PENDING",
    resolved: "RESOLVED",
    closed: "CLOSED"
  }, default: "OPEN"

  # hash key => [value]
  VALID_STATUS_TRANSITIONS = {
    "open" => [ "in_progress" ],
    "in_progress" => [ "pending", "resolved" ],
    "pending" => [ "in_progress", "resolved" ],
    "resolved" => [ "closed" ],
    "closed" => []
  }.freeze

  def can_transition_to?(new_status)
    VALID_STATUS_TRANSITIONS.fetch(status, []).include?(new_status)
  end

  # open bata inprogress lagna milxa = ticket.can_transition_to?("in_progress") # true
  # open bata resovled lagna mildaina cause include chaina value ma = ticket.can_transition_to?("resolved")    # false

  # Automatically set timestamps when ticket status changes
  before_update :set_status_timestamps

  private

  def set_status_timestamps
    if status_changed?
      case status
      when "resolved"
        self.resolved_at = Time.current
      when "closed"
        self.closed_at = Time.current
      end
    end
  end

  public


  validates :subject, presence: true
  validates :description, presence: true
end
