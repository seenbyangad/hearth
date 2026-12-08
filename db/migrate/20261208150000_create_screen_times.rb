# Version 6: how long each child used Hearth each day (for the daily time limit and the Parent corner)
class CreateScreenTimes < ActiveRecord::Migration[8.1]
  def change
    create_table :screen_times do |t|
      t.references :kid, null: false, foreign_key: true
      t.date :day, null: false
      t.integer :seconds, null: false, default: 0
      t.timestamps
    end
    add_index :screen_times, [:kid_id, :day], unique: true
  end
end
