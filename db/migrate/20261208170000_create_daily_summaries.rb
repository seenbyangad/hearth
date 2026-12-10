# Version 6, the Parent corner: "What they talked about", one short AI summary per child per day
class CreateDailySummaries < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_summaries do |t|
      t.references :kid, null: false, foreign_key: true
      t.date :day, null: false
      t.text :text
      t.integer :messages_count, null: false, default: 0 # how many messages it summarised (new ones = write it again)
      t.timestamps
    end
    add_index :daily_summaries, [:kid_id, :day], unique: true
  end
end
