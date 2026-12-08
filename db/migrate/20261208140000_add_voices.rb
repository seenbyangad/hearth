# Version 6: every friend talks out loud, in their own voice
class AddVoices < ActiveRecord::Migration[8.1]
  def change
    add_column :mentors, :voice, :string        # one of OpenAI's voices, like "sage" or "coral"
    add_column :mentors, :voice_style, :text    # how they speak, like "slowly and softly"
  end
end
