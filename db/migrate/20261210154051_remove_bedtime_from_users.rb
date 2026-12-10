# Simpler time on Hearth: one rule, minutes per day (no bedtime)
class RemoveBedtimeFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :bedtime_from, :string
    remove_column :users, :bedtime_to, :string
  end
end
