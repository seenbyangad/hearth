class AddPhotoStatusToMentors < ActiveRecord::Migration[8.1]
  def change
    # For characters: "drawing" while Hearth draws their picture, then "ready" or "failed"
    add_column :mentors, :photo_status, :string
  end
end
