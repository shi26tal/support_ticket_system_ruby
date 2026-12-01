class ChangeBodyToNotNullOnMessages < ActiveRecord::Migration[8.1]
  def change
    change_column_null :messages, :body, false
  end
end


# :messages → table name
# :body → column we want to change
# false → NULL is not allowed
