require "test_helper"

class CharactersTest < ActionDispatch::IntegrationTest
  # Everything the "Create a character" form sends
  def character_form(fields = {})
    {
      mentor: {
        name: "Rex",
        specialty: "Fitness",
        tagline: "One push-up at a time.",
        personality: "A bouncy dinosaur who cheers loudly.",
        appearance: "A small green dinosaur in a headband"
      }.merge(fields)
    }
  end

  test "visitors have to log in to create a character" do
    get new_mentor_path
    assert_redirected_to new_user_session_path
  end

  test "my characters and the Create card are in my village" do
    sign_in_as_kid kids(:leo)

    get root_path

    assert_select "h2", text: "Friends you made"
    assert_select ".mentor-card-name", text: "Olive"
    assert_select ".create-character-card", count: 1
  end

  test "the form opens" do
    sign_in_as_kid kids(:leo)

    get new_mentor_path

    assert_response :success
    assert_select "h1", text: "Make a new friend ✨"
  end

  test "creating a character saves it as mine and opens its page" do
    sign_in_as_kid kids(:leo)

    assert_difference("users(:angad).characters.count", 1) do
      post mentors_path, params: character_form
    end

    rex = Mentor.find_by(name: "Rex")
    assert_redirected_to mentor_path(rex)
    assert_includes rex.system_prompt, "A bouncy dinosaur who cheers loudly."
  end

  test "a character can't be created for someone else" do
    sign_in_as_kid kids(:leo)

    post mentors_path, params: character_form(user_id: users(:sam).id)

    assert_equal users(:angad), Mentor.find_by(name: "Rex").user
  end

  test "a form with missing fields shows errors and saves nothing" do
    sign_in_as_kid kids(:leo)

    assert_no_difference("Mentor.count") do
      post mentors_path, params: character_form(name: "", personality: "")
    end

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback", minimum: 2
  end

  test "with 10 characters, the Create card is gone and the form says why" do
    sign_in_as_kid kids(:leo)
    9.times { |i| post mentors_path, params: character_form(name: "Rex #{i}") }

    get root_path
    assert_select ".create-character-card", count: 0

    post mentors_path, params: character_form(name: "One too many")
    assert_response :unprocessable_entity
    assert_select ".alert", text: /up to 10 characters/
  end

  test "with 10 characters, the Create page sends me back to the village and says why" do
    sign_in_as_kid kids(:leo)
    9.times { |i| post mentors_path, params: character_form(name: "Rex #{i}") }

    get new_mentor_path

    assert_redirected_to root_path
    assert_match "up to 10 characters", flash[:alert]
  end

  test "after logging in, a parent goes to Who's playing? in parent mode" do
    post user_session_path, params: { user: { email: users(:angad).email, password: "password" } }

    assert_redirected_to play_path
    follow_redirect!
    assert_select "h1", text: "Who's playing?"
    assert_select ".kid-face-name", text: "Mia"
    assert_select ".kid-face-name", text: "Leo"
  end

  test "visitors can't edit, change, delete or redraw a character" do
    olive = mentors(:olive)

    get edit_mentor_path(olive)
    assert_redirected_to new_user_session_path
    patch mentor_path(olive), params: character_form(name: "Hacked")
    assert_redirected_to new_user_session_path
    delete mentor_path(olive)
    assert_redirected_to new_user_session_path
    post redraw_mentor_path(olive)
    assert_redirected_to new_user_session_path

    olive.reload
    assert_equal "Olive", olive.name
  end

  test "a character's first message and starters are saved, and the chat starts with that message" do
    sign_in_as_kid kids(:leo)

    post mentors_path, params: character_form(greeting: "*stomps happily* Ready to move?",
                                              starters: ["Let's train!", "", "I'm tired"])
    rex = Mentor.find_by(name: "Rex")
    assert_equal "*stomps happily* Ready to move?", rex.greeting
    assert_equal ["Let's train!", "I'm tired"], rex.starters
    rex.update!(approved_at: Time.current) # Leo's dad said ✅

    post mentor_chats_path(rex)
    follow_redirect!
    assert_select ".chat-bubble-mentor em", text: "stomps happily"
    assert_select ".chat-bubble-mentor", text: /Ready to move\?/
  end
end
