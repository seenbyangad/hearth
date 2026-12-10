class Message < ApplicationRecord
  # touch: true updates the chat's updated_at, so the newest chat goes to the top of the sidebar
  belongs_to :chat, touch: true

  # Version 6: the friend's answer, read aloud in their voice (see app/jobs/read_aloud_job.rb)
  has_one_attached :audio

  # "user" = written by the person, "assistant" = written by the mentor (the AI)
  validates :role, inclusion: { in: ["user", "assistant"] }
  # The mentor's message starts empty (the typing dots) and fills up while the AI writes it
  validates :content, presence: true, if: -> { role == "user" }

  # A child's phone number or email is hidden before it's ever saved (see app/models/private_info.rb)
  before_save :hide_private_info, if: -> { role == "user" }

  # As soon as a message is saved, add it to the chat page (live, through Action Cable)
  after_create_commit :broadcast_append_to_chat

  # Redraws this bubble on the chat page (autoplay: true plays its audio straight away)
  def broadcast_update(autoplay: false)
    broadcast_replace_to chat, partial: "messages/message", locals: { message: self, autoplay: autoplay }
  end

  # Shows this reply's quick reply buttons above the message box, live
  def broadcast_quick_replies
    broadcast_replace_to chat, target: "quick_replies", partial: "messages/quick_replies",
                               locals: { replies: quick_replies }
  end

  private

  def hide_private_info
    self.content = PrivateInfo.hide(content)
  end

  def broadcast_append_to_chat
    broadcast_append_to chat, target: "messages", partial: "messages/message", locals: { message: self }
  end
end
