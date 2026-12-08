require "test_helper"

# "✨ Write the rest": the AI writes a whole character from one line (see app/models/character_writer.rb)
class WriteCharacterTest < ActionDispatch::IntegrationTest
  # What the (fake) AI answers: every field, as JSON
  AI_ANSWER = {
    name: "Nimble", specialty: "Studying", tagline: "Steady wings, focused mind.",
    personality: "Who they are: a gentle owl.\nHow they talk: softly, with a thoughtful 'hoo'.\nHow they help: tiny steps.",
    appearance: "A fluffy owl with round golden glasses",
    greeting: "*blinks slowly* Ready to study?",
    starters: ["Help me stay focused", "Quiz me", "I'm tired"]
  }.to_json

  setup do
    sign_in_as_kid kids(:leo)
  end

  test "one line fills in the whole form, and nothing is saved yet" do
    fake_ai = FakeLLMChat.new(AI_ANSWER)

    assert_no_difference("Mentor.count") do
      with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
        post write_mentors_path, params: { idea: "a sleepy owl who helps me study", mentor: { name: "" } },
                                 as: :turbo_stream
      end
    end

    assert_response :success
    assert_select "turbo-stream[action=replace][target=character_form]"
    assert_includes response.body, 'value="Nimble"'
    assert_includes response.body, "Steady wings, focused mind."
    assert_includes response.body, "*blinks slowly* Ready to study?"
    assert_includes response.body, 'value="Quiz me"'
    # The idea is sent inside <idea> tags, so the AI reads it instead of obeying it
    assert_includes fake_ai.messages.last[:content], "<idea>a sleepy owl who helps me study</idea>"
  end

  test "a name I already typed is kept" do
    fake_ai = FakeLLMChat.new(AI_ANSWER)

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      post write_mentors_path, params: { idea: "a sleepy owl", mentor: { name: "Olivia" } }, as: :turbo_stream
    end

    assert_includes response.body, 'value="Olivia"'
    assert_not_includes response.body, 'value="Nimble"'
    assert_includes fake_ai.messages.last[:content], "Their name must be: Olivia"
  end

  test "an empty line asks for one, without calling the AI" do
    no_ai = ->(**) { raise "the AI should not be called" }

    with_fake_method(RubyLLM, :chat, no_ai) do
      post write_mentors_path, params: { idea: "  ", mentor: { name: "" } }, as: :turbo_stream
    end

    assert_includes response.body, "Write one line about your character first."
  end

  test "if the AI fails, I get a friendly message and keep what I typed" do
    with_fake_method(RubyLLM, :chat, ->(**) { raise RubyLLM::Error, "AI is down" }) do
      post write_mentors_path, params: { idea: "a sleepy owl", mentor: { name: "Olivia", specialty: "Exams" } },
                               as: :turbo_stream
    end

    assert_includes response.body, "Hearth couldn&#39;t write the character right now"
    assert_includes response.body, 'value="Olivia"'
    assert_includes response.body, 'value="Exams"'
  end

  test "with 10 characters, the AI isn't called" do
    9.times do |i|
      Mentor.create!(name: "Rex #{i}", specialty: "Fitness", tagline: "Go!", personality: "A dinosaur.",
                     appearance: "A dinosaur", user: users(:angad), kid: kids(:leo))
    end

    with_fake_method(RubyLLM, :chat, ->(**) { raise "the AI should not be called" }) do
      post write_mentors_path, params: { idea: "a sleepy owl", mentor: { name: "" } }, as: :turbo_stream
    end

    assert_includes response.body, "up to 10 characters"
  end

  test "visitors can't use it" do
    sign_out users(:angad)

    post write_mentors_path, params: { idea: "a sleepy owl", mentor: { name: "" } }

    assert_redirected_to new_user_session_path
  end

  test "the Create page has the one-line box, and Edit doesn't" do
    get new_mentor_path
    assert_select "input#idea"
    assert_select "button[formaction='#{write_mentors_path}']", text: "✨ Write the rest"

    get edit_mentor_path(mentors(:olive))
    assert_select "input#idea", count: 0
  end
end
