
class RefreshTokenService
  TOKEN_LIFETIME = 30.days

  # Generate and store a new refresh token.
  def self.issue(user, family_id: SecureRandom.uuid,  expires_in: TOKEN_LIFETIME, expires_at: nil)
    raw_token = SecureRandom.urlsafe_base64(64)

    record = user.refresh_tokens.create!(
      token_digest: Digest::SHA256.hexdigest(raw_token),
      family_id: family_id,
      expires_at: expires_at || expires_in.from_now
    )

    {
      token: raw_token,
      record: record
    }
  end

  # Validate an existing token and rotate it.
  def self.rotate(raw_token)
    return { status: :invalid } if raw_token.blank?

    digest = Digest::SHA256.hexdigest(raw_token)
    result = nil

    RefreshToken.transaction do
      record = RefreshToken.lock.find_by(token_digest: digest)

      unless record
        result = { status: :invalid }
        next
      end

      if record.revoked_at.present?
        revoke_family(record.family_id)
        result = { status: :reuse_detected }
        next
      end

      if record.expires_at <= Time.current
        record.update!(revoked_at: Time.current)
        result = { status: :invalid }
        next
      end

      replacement = issue(
        record.user,
        family_id: record.family_id,
        expires_at: record.expires_at
      )

      record.update!(
        revoked_at: Time.current,
        replaced_by: replacement[:record]
      )

      result = {
        status: :success,
        token: replacement[:token],
        record: replacement[:record]
      }
    end

    result
  end

  # Revoke every active token in a session family.
  def self.revoke_family(family_id)
    RefreshToken
      .where(family_id: family_id, revoked_at: nil)
      .update_all(
        revoked_at: Time.current,
        updated_at: Time.current
      )
  end

  # logout
  def self.revoke(raw_token)
    return false if raw_token.blank?

    digest = Digest::SHA256.hexdigest(raw_token)

    record = RefreshToken.find_by(token_digest: digest)

    return false unless record

    revoke_family(record.family_id)

    true
  end

  private_class_method :revoke_family
end
