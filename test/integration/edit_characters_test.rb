require "test_helper"

class EditCharactersTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @olive = mentors(:olive)
  end

  test "I can open the edit form for my character" do
    sign_in users(:angad)

    get edit_mentor_path(@olive)

    assert_response :success
    assert_select "h1", text: "Edit Olive"
  end

  test "changing the motto saves it without drawing again" do
    sign_in users(:angad)

    assert_no_enqueued_jobs(only: DrawCharacterJob) do
      patch mentor_path(@olive), params: { mentor: { tagline: "Tiny steps, calm exams." } }
    end

    assert_redirected_to mentor_path(@olive)
    assert_equal "Tiny steps, calm exams.", @olive.reload.tagline
    assert_includes @olive.system_prompt, "Tiny steps, calm exams."
  end

  test "changing the look draws them again" do
    sign_in users(:angad)

    assert_enqueued_with(job: DrawCharacterJob) do
      patch mentor_path(@olive), params: { mentor: { appearance: "A tiny owl in a raincoat" } }
    end

    assert @olive.reload.drawing?
  end

  test "an empty field shows an error and saves nothing" do
    sign_in users(:angad)

    patch mentor_path(@olive), params: { mentor: { name: "" } }

    assert_response :unprocessable_entity
    assert_equal "Olive", @olive.reload.name
  end

  test "deleting my character deletes our chat and what they remember, and goes back to the village" do
    sign_in users(:angad)
    chat = Chat.create!(title: "Chat with Olive", user: users(:angad), mentor: @olive)
    Message.create!(role: "user", content: "Help me study", chat: chat)
    Memory.create!(content: "Has a maths exam on Friday.", user: users(:angad), mentor: @olive)

    delete mentor_path(@olive)

    assert_redirected_to root_path
    assert_not Mentor.exists?(@olive.id)
    assert_not Chat.exists?(chat.id)
    assert_equal 0, Memory.where(mentor_id: @olive.id).count
  end

  # (sign_in before each request: after a "not found" page the test login isn't kept)
  test "someone else can't edit, change or delete my character" do
    sign_in users(:sam)
    get edit_mentor_path(@olive)
    assert_response :not_found

    sign_in users(:sam)
    patch mentor_path(@olive), params: { mentor: { name: "Hacked" } }
    assert_response :not_found

    sign_in users(:sam)
    delete mentor_path(@olive)
    assert_response :not_found

    assert_equal "Olive", @olive.reload.name
  end

  test "village mentors can't be edited or deleted" do
    sign_in users(:angad)

    delete mentor_path(mentors(:bao))

    assert_response :not_found
    assert Mentor.exists?(mentors(:bao).id)
  end
end
