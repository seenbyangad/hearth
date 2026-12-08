require "test_helper"

# Version 6: family accounts, "Who's playing?", kid mode and the parent PIN
class FamilyTest < ActionDispatch::IntegrationTest
  test "a new parent signs up and is asked to choose a PIN and add their children" do
    post user_registration_path, params: { user: { first_name: "Priya", email: "priya@example.com",
                                                   password: "secret123", password_confirmation: "secret123" } }

    assert_redirected_to parent_path
    follow_redirect!
    assert_select "h2", text: "Let's set up Hearth for your family"

    patch pin_path, params: { pin: "4321" }
    assert_redirected_to parent_path

    post kids_path, params: { kid: { name: " Mia ", age: 6, avatar: "🐸", daily_minutes: 30 } }
    assert_redirected_to parent_path
    mia = User.find_by(email: "priya@example.com").kids.first
    assert_equal "Mia", mia.name

    get play_path
    assert_select ".kid-face-name", text: "Mia"
  end

  test "a PIN must be 4 numbers" do
    sign_in_as_parent users(:angad)

    patch pin_path, params: { pin: "12a" }

    assert_response :unprocessable_entity
    assert users(:angad).reload.authenticate_pin("1234") # the old PIN still works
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
    assert_redirected_to new_pin_path
    get edit_kid_path(kids(:mia))
    assert_redirected_to new_pin_path
    get edit_user_registration_path
    assert_redirected_to root_path
    post approve_mentor_path(mentors(:olive))
    assert_redirected_to new_pin_path
  end

  test "the right PIN leaves kid mode and opens the Parent corner" do
    sign_in_as_kid kids(:mia)

    post pin_path, params: { pin: "1234" }

    assert_redirected_to parent_path
    follow_redirect!
    assert_select "h3", text: /Mia/
    assert_select "h3", text: /Leo/
  end

  test "a wrong PIN keeps kid mode, and after 5 wrong tries even the right PIN waits 5 minutes" do
    sign_in_as_kid kids(:mia)

    5.times { post pin_path, params: { pin: "0000" } }
    post pin_path, params: { pin: "1234" }
    assert_redirected_to new_pin_path
    assert_match "Too many tries", flash[:alert]

    travel 6.minutes do
      post pin_path, params: { pin: "1234" }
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

    assert_redirected_to new_pin_path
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
    post pin_path, params: { pin: "1234" }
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
    assert_redirected_to new_pin_path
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
