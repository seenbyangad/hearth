# Version 6 bonus: live calls (talk at the same time, like a phone call). Off unless the parent turns it on.
class AddLiveCallsToKids < ActiveRecord::Migration[8.1]
  def change
    add_column :kids, :live_calls_on, :boolean, null: false, default: false
  end
end
