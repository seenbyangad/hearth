require "test_helper"

# Version 6: family accounts, "Who's playing?", kid mode and the "Grown-ups" password
class FamilyTest < ActionDispatch::IntegrationTest
  test "one sign up page: the grown-up and their first child, then the child is playing right away" do
    post user_registration_path, params: { user: { first_name: "Priya", email: "priya@example.com",
                                                   password: "secret123",
                                                   kids_attributes: { "0" => { name: " Mia ", age: 6 } } } }

    assert_redirected_to root_path
    follow_redirect!
    assert_select "h1", text: /Hi Mia/
    mia = User.find_by(email: "priya@example.com").kids.first
    assert_equal "Mia", mia.name
    assert_includes Kid::AVATARS, mia.avatar # a random animal
  end

  test "signing up needs the child's name and age" do
    assert_no_difference("User.count") do
      post user_registration_path, params: { user: { first_name: "Priya", email: "priya@example.com",
                                                     password: "secret123",
                                                     kids_attributes: { "0" => { name: "", age: "" } } } }
    end

    assert_response :unprocessable_entity
    assert_select "input[name='user[kids_attributes][0][name]']"
  end

  test "tapping a face starts kid mode: the village says hi to the child" do
    sign_in_as_parent users(:angad)

    post play_kid_path(kids(:mia))
    follow_redirect!

    assert_select "h1", text: /Hi Mia/
    assert_select ".sidebar-kid", text: /Mia/
  end

  test "in kid mode, the Parent corner, the settings and My account need the PIN" do
    sign_in_as_kid kids(:mia)

    get parent_path
    assert_redirected_to grown_ups_path
    get edit_kid_path(kids(:mia))
    assert_redirected_to grown_ups_path
    get edit_user_registration_path
    assert_redirected_to root_path
    post approve_mentor_path(mentors(:olive))
    assert_redirected_to grown_ups_path
  end

  test "the account password leaves kid mode and opens the Parent corner" do
    sign_in_as_kid kids(:mia)

    post grown_ups_path, params: { password: "password" }

    assert_redirected_to parent_path
    follow_redirect!
    assert_select "h3", text: /Mia/
    assert_select "h3", text: /Leo/
  end

  test "a wrong password keeps kid mode, and after 5 wrong tries even the right one waits 5 minutes" do
    sign_in_as_kid kids(:mia)

    5.times { post grown_ups_path, params: { password: "wrong" } }
    post grown_ups_path, params: { password: "password" }
    assert_redirected_to grown_ups_path
    assert_match "Too many tries", flash[:alert]

    travel 6.minutes do
      post grown_ups_path, params: { password: "password" }
      assert_redirected_to parent_path
    end
  end

  test "brothers and sisters can't open each other's chats" do
    sign_in_as_kid kids(:mia)

    get chat_path(chats(:leo_bao))

    assert_response :not_found
  end

  test "a parent can't see or change another family's children" do
    sign_in_as_parent users(:angad)

    get edit_kid_path(kids(:zoe))
    assert_response :not_found
    post play_kid_path(kids(:zoe))
    assert_response :not_found
  end

  test "a grown-up who hasn't typed the PIN is sent to the PIN, not to the village" do
    sign_in users(:angad) # logged in, but neither a child nor the PIN chose a mode yet

    get root_path

    assert_redirected_to grown_ups_path
  end

  test "in parent mode, the village sends the grown-up to Who's playing?" do
    sign_in_as_parent users(:angad)

    get root_path

    assert_redirected_to play_path
  end

  test "a friend the parent turned off is hidden, and the child can't start a chat with them" do
    kids(:mia).update!(allowed_friend_ids: [mentors(:bao).id]) # Pepper has no tick
    sign_in_as_kid kids(:mia)

    get root_path
    assert_select ".mentor-card-name", text: "Pepper", count: 0

    post mentor_chats_path(mentors(:pepper))
    assert_response :not_found
  end

  test "a friend a child makes waits for the parent's ✅ before they can chat" do
    sign_in_as_kid kids(:mia)
    post mentors_path, params: { mentor: { name: "Sparkle", specialty: "Maths", tagline: "Numbers are magic!",
                                           personality: "A rainbow cat who loves counting.",
                                           appearance: "A rainbow cat" } }
    sparkle = Mentor.find_by(name: "Sparkle")
    assert_equal kids(:mia), sparkle.kid
    assert sparkle.waiting_for_approval?

    get root_path
    assert_select ".mentor-waiting", text: /Waiting for your grown-up/
    post mentor_chats_path(sparkle)
    assert_response :not_found

    # The parent says yes in the Parent corner
    post grown_ups_path, params: { password: "password" }
    post approve_mentor_path(sparkle)
    assert sparkle.reload.approved?

    post play_kid_path(kids(:mia))
    post mentor_chats_path(sparkle)
    assert_redirected_to call_chat_path(Chat.find_by(kid: kids(:mia), mentor: sparkle)) # Mia is 6: the call screen
  end

  test "removing a child deletes their chats and memories" do
    sign_in_as_parent users(:angad)

    assert_difference(["Chat.count", "Memory.count"], -1) do
      delete kid_path(kids(:leo))
    end
    assert_redirected_to parent_path
  end

  test "a child can't get parent mode by opening the log in, sign up or password pages" do
    sign_in_as_kid kids(:leo)

    get new_user_session_path
    get new_user_registration_path
    get new_user_password_path

    get parent_path
    assert_redirected_to grown_ups_path
    get root_path
    assert_response :success # still Leo's village
  end

  test "a real log in starts parent mode" do
    post user_session_path, params: { user: { email: users(:angad).email, password: "password" } }

    get parent_path
    assert_response :success
  end

  test "a friend the parent turned off closes their old chat too (the parent can still read it)" do
    kids(:leo).update!(allowed_friend_ids: [mentors(:pepper).id]) # Bao has no tick
    sign_in_as_kid kids(:leo)

    get chat_path(chats(:leo_bao))
    assert_response :not_found
    post chat_messages_path(chats(:leo_bao)), params: { message: { content: "hi" } }, as: :turbo_stream
    assert_response :not_found
    get mentor_path(mentors(:bao))
    assert_response :not_found
    get root_path
    assert_select ".sidebar-chat-name", text: "Bao", count: 0

    sign_in_as_parent users(:angad)
    get parent_chat_path(chats(:leo_bao))
    assert_response :success
  end

  test "changing an approved friend needs the grown-up's ✅ again" do
    sign_in_as_kid kids(:leo)

    patch mentor_path(mentors(:olive)), params: { mentor: { personality: "Something completely different." } }

    assert_not mentors(:olive).reload.approved?
  end
end
