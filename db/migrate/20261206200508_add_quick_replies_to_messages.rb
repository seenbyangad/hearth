class AddQuickRepliesToMessages < ActiveRecord::Migration[8.1]
  def change
    # Up to 3 short things the user might say next, shown as buttons under the mentor's reply (a list, saved as JSON)
    add_column :messages, :quick_replies, :jsonb, default: [], null: false
  end
end
