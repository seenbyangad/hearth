require "test_helper"

class ChatsTest < ActionDispatch::IntegrationTest
  test "visitors have to log in to see their chats" do
    get chats_path
    assert_redirected_to new_user_session_path
  end

  test "Talk to Bao opens the chat I already have" do
    sign_in_as_kid kids(:leo)

    assert_no_difference("Chat.count") do
      post mentor_chats_path(mentors(:bao))
    end

    assert_redirected_to chat_path(chats(:leo_bao))
  end

  test "in the village, tapping a friend's card opens the chat (no profile page in between)" do
    sign_in_as_kid kids(:leo)

    get root_path

    assert_select "form[action='#{mentor_chats_path(mentors(:pepper))}'] button.mentor-card", text: /Pepper/
  end

  test "a friend still waiting for the grown-up's ✅ opens their page, not a chat" do
    sign_in_as_kid kids(:leo)
    mentors(:olive).update!(approved_at: nil)

    get root_path

    assert_select "a.mentor-card[href='#{mentor_path(mentors(:olive))}']", text: /Waiting for your grown-up/
    assert_select "form[action='#{mentor_chats_path(mentors(:olive))}']", count: 0
  end

  test "Talk to Pepper starts a chat the first time" do
    sign_in_as_kid kids(:leo)

    assert_difference("Chat.count", 1) do
      post mentor_chats_path(mentors(:pepper))
    end

    assert_redirected_to chat_path(Chat.last)
  end

  test "I can't open someone else's chat" do
    sign_in_as_kid kids(:leo)

    get chat_path(chats(:zoe_bao))

    assert_response :not_found
  end

  test "the sidebar lists each mentor once, with a preview" do
    sign_in_as_kid kids(:leo)

    get chats_path

    assert_response :success
    assert_select ".sidebar-chat-name", text: "Bao", count: 1
    assert_select ".sidebar-chat-preview", text: /Let's take one small step/
  end

  test "a parent can delete their child's chat, with its messages, in the Parent corner" do
    sign_in_as_parent users(:angad)

    assert_difference("Message.count", -2) do
      delete chat_path(chats(:leo_bao))
    end

    assert_redirected_to parent_path
    assert_not Chat.exists?(chats(:leo_bao).id)
  end

  test "children can't delete chats (so their grown-up can always see them)" do
    sign_in_as_kid kids(:leo)

    delete chat_path(chats(:leo_bao))

    assert_redirected_to grown_ups_path
    assert Chat.exists?(chats(:leo_bao).id)
  end

  test "a parent can't delete another family's chat" do
    sign_in_as_parent users(:angad)

    delete chat_path(chats(:zoe_bao))

    assert_response :not_found
    assert Chat.exists?(chats(:zoe_bao).id)
  end

  test "the chat page shows quick reply buttons that send their text" do
    sign_in_as_kid kids(:leo)
    messages(:bao_reply).update!(quick_replies: ["Give me a tiny step", "I feel better"])

    get chat_path(chats(:leo_bao))

    assert_select "#quick_replies button.quick-reply", count: 2
    assert_select "#quick_replies button[data-action='chat#sendQuickReply'][data-chat-text-param='Give me a tiny step']"
  end
end
