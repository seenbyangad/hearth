class AddGreetingAndStartersToMentors < ActiveRecord::Migration[8.1]
  def change
    # A character's first message, in their own voice (e.g. "*blinks slowly* Oh, hello...")
    add_column :mentors, :greeting, :text
    # Up to 3 short things you might say first, shown as buttons in a new chat (a list, saved as JSON)
    add_column :mentors, :starters, :jsonb, default: [], null: false
  end
end
