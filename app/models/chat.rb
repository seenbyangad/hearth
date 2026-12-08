class Chat < ApplicationRecord
  belongs_to :kid # the child having this chat (version 6)
  belongs_to :mentor
  # (alerts first: they point to messages, so they must be deleted before them)
  has_many :safety_alerts, dependent: :destroy
  has_many :messages, dependent: :destroy

  validates :title, presence: true
  # One chat per child and mentor (the database has the same rule, see db/schema.rb)
  validates :mentor, uniqueness: { scope: :kid }

  # The buttons to show above the message box:
  # in a new chat, the mentor's conversation starters; then the quick replies of the mentor's newest reply
  def quick_replies
    last_message = messages.order(:created_at).last

    if last_message.nil?
      mentor.starters
    elsif last_message.role == "assistant"
      last_message.quick_replies
    else
      []
    end
  end

  # A short preview of the last message, for the sidebar and the "My chats" page
  def preview
    last_message = messages.order(:created_at).last

    if last_message
      last_message.content.delete("*").truncate(60) # no **bold** or *italics* stars in the short preview
    else
      "Say hi to #{mentor.name}!"
    end
  end
end
