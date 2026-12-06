require "test_helper"

class ChatTest < ActiveSupport::TestCase
  test "a user can only have one chat with each mentor" do
    second_chat = Chat.new(title: "Another chat", user: users(:angad), mentor: mentors(:bao))

    assert_not second_chat.valid?
  end

  test "another user can still chat with the same mentor" do
    chat = Chat.new(title: "Chat with Pepper", user: users(:sam), mentor: mentors(:pepper))

    assert chat.valid?
  end

  test "the preview is the last message" do
    assert_equal "That sounds like a lot. Let's take one small step.", chats(:angad_bao).preview
  end

  test "the preview hides the stars of **bold** and *italics*" do
    chat = chats(:angad_bao)
    Message.create!(role: "assistant", content: "*smiles* You did **great**.", chat: chat)

    assert_equal "smiles You did great.", chat.preview
  end

  test "the preview says hi when there are no messages yet" do
    chat = Chat.create!(title: "Chat with Pepper", user: users(:angad), mentor: mentors(:pepper))

    assert_equal "Say hi to Pepper!", chat.preview
  end

  test "quick replies: the mentor's starters in a new chat, then the buttons of the newest reply" do
    olive = mentors(:olive)
    olive.update!(starters: ["Quiz me", "I'm tired"])
    chat = Chat.create!(title: "Chat with Olive", user: users(:angad), mentor: olive)
    assert_equal ["Quiz me", "I'm tired"], chat.quick_replies

    Message.create!(role: "user", content: "Hi", chat: chat)
    assert_equal [], chat.quick_replies # waiting for Olive's reply

    Message.create!(role: "assistant", content: "Hoo!", chat: chat, quick_replies: ["Help me revise"])
    assert_equal ["Help me revise"], chat.quick_replies
  end
end
