# Version 6: chats, memories and characters now belong to a child, not to the parent.
# Families that already have chats get one child with the parent's first name, so nothing is lost.
class MoveChatsAndMemoriesToKids < ActiveRecord::Migration[8.1]
  # Small copies of the models, just for this migration (the real models will keep changing)
  class MigrationUser < ApplicationRecord
    self.table_name = "users"
  end

  class MigrationKid < ApplicationRecord
    self.table_name = "kids"
  end

  def up
    add_reference :chats, :kid, foreign_key: true
    add_reference :memories, :kid, foreign_key: true
    add_reference :mentors, :kid, foreign_key: true
    # A character a child makes waits for their grown-up's ✅ before they can talk to it
    add_column :mentors, :approved_at, :datetime

    MigrationUser.find_each do |user|
      has_stuff = select_value("SELECT COUNT(*) FROM chats WHERE user_id = #{user.id}").to_i.positive? ||
                  select_value("SELECT COUNT(*) FROM memories WHERE user_id = #{user.id}").to_i.positive? ||
                  select_value("SELECT COUNT(*) FROM mentors WHERE user_id = #{user.id}").to_i.positive?
      next unless has_stuff

      kid = MigrationKid.create!(user_id: user.id, name: user.first_name.presence || "Kid", age: 9, avatar: "🦊")
      execute("UPDATE chats SET kid_id = #{kid.id} WHERE user_id = #{user.id}")
      execute("UPDATE memories SET kid_id = #{kid.id} WHERE user_id = #{user.id}")
      execute("UPDATE mentors SET kid_id = #{kid.id}, approved_at = NOW() WHERE user_id = #{user.id}")
    end

    change_column_null :chats, :kid_id, false
    change_column_null :memories, :kid_id, false

    # One chat per child and friend (it used to be one per user and mentor)
    remove_index :chats, [:user_id, :mentor_id]
    add_index :chats, [:kid_id, :mentor_id], unique: true

    # The parent is found through the child now
    remove_reference :chats, :user, foreign_key: true, index: true
    remove_reference :memories, :user, foreign_key: true, index: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
