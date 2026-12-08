# Version 6 (Hearth for Kids): the children of a family. The parent is the user who signed up.
class CreateKids < ActiveRecord::Migration[8.1]
  def change
    create_table :kids do |t|
      t.references :user, null: false, foreign_key: true # the parent
      t.string :name, null: false                          # a first name or a nickname, never a full name
      t.integer :age, null: false                          # 4 to 12
      t.string :avatar, null: false                        # an animal emoji to tap, never a photo of the child
      t.integer :daily_minutes, null: false, default: 30   # how long they can use Hearth each day
      t.boolean :voice_on, null: false, default: true      # friends read their answers aloud
      t.jsonb :hidden_mentor_ids, null: false, default: [] # village friends the parent turned off
      t.timestamps
    end

    # The parent's 4-digit PIN (scrambled like a password) and the family's bedtime, like "19:30" to "07:00"
    add_column :users, :pin_digest, :string
    add_column :users, :bedtime_from, :string
    add_column :users, :bedtime_to, :string
  end
end
