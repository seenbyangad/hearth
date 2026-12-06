class AddUniqueIndexToChats < ActiveRecord::Migration[8.1]
  def change
    # One chat per mentor: the database refuses a second chat with the same user and mentor
    add_index :chats, [:user_id, :mentor_id], unique: true
  end
end
