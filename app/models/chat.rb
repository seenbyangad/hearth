class Chat < ApplicationRecord
  belongs_to :user
  belongs_to :mentor
  has_many :messages, dependent: :destroy

  validates :title, presence: true
  # One chat per mentor (the database has the same rule, see db/schema.rb)
  validates :mentor, uniqueness: { scope: :user }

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
