
class RefreshToken < ApplicationRecord
  belongs_to :user

  belongs_to :replaced_by,
             class_name: "RefreshToken",
             optional: true

  has_one :previous_token,
          class_name: "RefreshToken",
          foreign_key: :replaced_by_id

  before_validation :generate_family_id, on: :create

  validates :token_digest, presence: true, uniqueness: true
  validates :family_id, presence: true
  validates :expires_at, presence: true

  scope :active, -> {
    where(revoked_at: nil)
      .where("expires_at > ?", Time.current)
  }

  def active?
    revoked_at.nil? && expires_at.future?
  end

  private

  def generate_family_id
    self.family_id ||= SecureRandom.uuid
  end
end
