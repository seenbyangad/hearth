# Simpler voice: every answer gets a "🔊 Listen" button (no setting), and live calls are gone
class RemoveVoiceAndLiveCallsFromKids < ActiveRecord::Migration[8.1]
  def change
    remove_column :kids, :voice_on, :boolean, default: true, null: false
    remove_column :kids, :live_calls_on, :boolean, default: false, null: false
  end
end
