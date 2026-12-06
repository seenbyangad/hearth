require "test_helper"

class MessageTest < ActiveSupport::TestCase
  test "a message needs some content" do
    message = Message.new(role: "user", content: "")
    assert_not message.valid?
  end

  test "the role must be user or assistant" do
    message = Message.new(role: "robot", content: "Hello")
    assert_not message.valid?
    assert_includes message.errors[:role], "is not included in the list"
  end

  test "a mentor message can start empty (it shows the typing dots)" do
    message = Message.new(role: "assistant", content: "", chat: chats(:angad_bao))
    assert message.valid?
  end

  test "a new message moves its chat to the top of the sidebar" do
    chat = chats(:angad_bao)
    chat.update_column(:updated_at, 1.day.ago)

    Message.create!(role: "user", content: "Hello again", chat: chat)

    assert chat.reload.updated_at > 1.minute.ago
  end
end
