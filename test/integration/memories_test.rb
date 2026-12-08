require "test_helper"

class MemoriesTest < ActionDispatch::IntegrationTest
  test "Bao's page lists what Bao remembers about me" do
    sign_in_as_kid kids(:leo)

    get mentor_path(mentors(:bao))

    assert_select "h2", text: "What Bao remembers about you"
    assert_select ".profile-memory", text: /Has a spelling test on Friday/
  end

  test "with no memories yet, the page explains what will happen" do
    sign_in_as_kid kids(:leo)

    get mentor_path(mentors(:pepper))

    assert_select ".profile-memories-empty", text: /Pepper will remember/
  end

  test "visitors don't see the memories section" do
    get mentor_path(mentors(:bao))

    assert_select "h2", text: /remembers about you/, count: 0
  end

  test "Forget deletes the memory and goes back to the mentor's page" do
    sign_in_as_kid kids(:leo)

    assert_difference("Memory.count", -1) do
      delete memory_path(memories(:deadlines))
    end

    assert_redirected_to mentor_path(mentors(:bao))
  end

  test "I can't make someone else's mentor forget them" do
    sign_in_as_kid kids(:zoe)

    assert_no_difference("Memory.count") do
      delete memory_path(memories(:deadlines))
    end

    assert_response :not_found
  end

  test "memories stay when I delete my chat (Bao still remembers me)" do
    sign_in_as_kid kids(:leo)

    assert_no_difference("Memory.count") do
      delete chat_path(chats(:leo_bao))
    end
  end
end
