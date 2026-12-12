class Message < ApplicationRecord
  # Each message belongs to one ticket.
  belongs_to :ticket
  # Each message has one sender.
  belongs_to :user

  # A message cannot be empty.
  validates :body, presence: true
end
