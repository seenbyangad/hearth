# Something a mentor remembers about a user, like "Has three deadlines this week".
# Memories are made by RememberJob after each chat message (see app/jobs/remember_job.rb).
class Memory < ApplicationRecord
  belongs_to :kid # what a friend remembers is about one child
  belongs_to :mentor

  validates :content, presence: true

  # Shows "💭 Bao will remember: ..." under the mentor's reply on the chat page (live, through Action Cable)
  def broadcast_note(chat)
    broadcast_append_to chat, target: "messages", partial: "memories/note", locals: { memory: self }
  end
end
