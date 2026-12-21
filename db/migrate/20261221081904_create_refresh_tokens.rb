
class CreateRefreshTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :refresh_tokens do |t|
      t.references :user, type: :uuid, null: false, foreign_key: true

      # Store only the SHA-256 digest, never the raw token.
      t.string :token_digest, null: false

      # Groups tokens belonging to the same login session.
      t.uuid :family_id, null: false

      t.datetime :expires_at, null: false
      t.datetime :revoked_at

      # Points to the token that replaced this one.
      t.references :replaced_by,
                   foreign_key: {
                     to_table: :refresh_tokens
                   },
                   index: true

      t.timestamps
    end

    add_index :refresh_tokens, :token_digest, unique: true
    add_index :refresh_tokens, :family_id
    add_index :refresh_tokens, :expires_at
  end
end
