class AddCharacterFieldsToMentors < ActiveRecord::Migration[8.1]
  def change
    # The user who made this character. Empty (null) for the village mentors like Bao.
    add_reference :mentors, :user, null: true, foreign_key: true
    # How the character talks and acts, written by the user in the form
    add_column :mentors, :personality, :text
    # What the character looks like, used to draw their picture
    add_column :mentors, :appearance, :text
  end
end
