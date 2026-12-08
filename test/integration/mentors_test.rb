require "test_helper"

class MentorsTest < ActionDispatch::IntegrationTest
  test "visitors see the village mentors but no one's characters" do
    get root_path

    assert_response :success
    assert_select "body", text: /Pepper/
    assert_select "body", text: /Olive/, count: 0
  end

  test "other users don't see my characters in their village" do
    sign_in_as_kid kids(:zoe)

    get root_path

    assert_select "body", text: /Olive/, count: 0
  end

  test "I can open my own character's page" do
    sign_in_as_kid kids(:leo)

    get mentor_path(mentors(:olive))

    assert_response :success
    assert_select "h1", text: "Olive"
  end

  test "someone else's character is not found, even with the right URL" do
    sign_in_as_kid kids(:zoe)

    get mentor_path(mentors(:olive))

    assert_response :not_found
  end

  test "visitors can't open a character either" do
    get mentor_path(mentors(:olive))

    assert_response :not_found
  end

  test "I can't start a chat with someone else's character" do
    sign_in_as_kid kids(:zoe)

    assert_no_difference("Chat.count") do
      post mentor_chats_path(mentors(:olive))
    end

    assert_response :not_found
  end

  test "I can start a chat with my own character" do
    sign_in_as_kid kids(:leo)

    assert_difference("Chat.count", 1) do
      post mentor_chats_path(mentors(:olive))
    end
  end
end
