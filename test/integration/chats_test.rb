require "test_helper"

class ChatsTest < ActionDispatch::IntegrationTest
  test "visitors have to log in to see their chats" do
    get chats_path
    assert_redirected_to new_user_session_path
  end

  test "Talk to Bao opens the chat I already have" do
    sign_in users(:angad)

    assert_no_difference("Chat.count") do
      post mentor_chats_path(mentors(:bao))
    end

    assert_redirected_to chat_path(chats(:angad_bao))
  end

  test "Talk to Pepper starts a chat the first time" do
    sign_in users(:angad)

    assert_difference("Chat.count", 1) do
      post mentor_chats_path(mentors(:pepper))
    end

    assert_redirected_to chat_path(Chat.last)
  end

  test "I can't open someone else's chat" do
    sign_in users(:angad)

    get chat_path(chats(:sam_bao))

    assert_response :not_found
  end

  test "the sidebar lists each mentor once, with a preview" do
    sign_in users(:angad)

    get chats_path

    assert_response :success
    assert_select ".sidebar-chat-name", text: "Bao", count: 1
    assert_select ".sidebar-chat-preview", text: /Let's take one small step/
  end

  test "deleting a chat deletes its messages and goes back to the village" do
    sign_in users(:angad)

    assert_difference("Message.count", -2) do
      delete chat_path(chats(:angad_bao))
    end

    assert_redirected_to root_path
    assert_not Chat.exists?(chats(:angad_bao).id)
  end

  test "I can't delete someone else's chat" do
    sign_in users(:angad)

    delete chat_path(chats(:sam_bao))

    assert_response :not_found
    assert Chat.exists?(chats(:sam_bao).id)
  end

  test "the chat page shows quick reply buttons that send their text" do
    sign_in users(:angad)
    messages(:bao_reply).update!(quick_replies: ["Give me a tiny step", "I feel better"])

    get chat_path(chats(:angad_bao))

    assert_select "#quick_replies button.quick-reply", count: 2
    assert_select "#quick_replies button[data-action='chat#sendQuickReply'][data-chat-text-param='Give me a tiny step']"
  end
end
