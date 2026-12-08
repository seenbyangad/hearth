require "test_helper"

# Version 6 bonus: ⚡ live calls (ages 10 to 12, only when the parent turns them on)
class LiveCallsTest < ActionDispatch::IntegrationTest
  FakeResponse = Struct.new(:body)

  setup do
    kids(:leo).update!(live_calls_on: true) # Leo is 10
  end

  test "a live call gets a one-minute key, with Hearth's rules for children in it" do
    sign_in_as_kid kids(:leo)

    sent = nil # what we asked OpenAI for (inside the fake, `self` is Net::HTTP, so we keep it in a local variable)
    fake_openai = ->(_uri, body, _headers) { (sent = JSON.parse(body)) && FakeResponse.new({ value: "ek_pretend" }.to_json) }

    with_fake_method(Net::HTTP, :post, fake_openai) do
      post chat_live_call_path(chats(:leo_bao))
    end

    assert_equal "ek_pretend", response.parsed_body["key"]
    assert_equal 60, sent["expires_after"]["seconds"]
    assert_includes sent["session"]["instructions"], "Hearth's rules for children"
  end

  test "no live calls when the parent didn't turn them on, or for children under 10" do
    kids(:leo).update!(live_calls_on: false)
    sign_in_as_kid kids(:leo)
    post chat_live_call_path(chats(:leo_bao))
    assert_response :forbidden

    kids(:mia).update!(live_calls_on: true) # Mia is 6
    sign_in_as_kid kids(:mia)
    chat = Chat.create!(title: "Chat with Bao", kid: kids(:mia), mentor: mentors(:bao))
    post chat_live_call_path(chat)
    assert_response :forbidden
  end

  test "the call screen shows the ⚡ button only when live calls are allowed" do
    sign_in_as_kid kids(:leo)
    get call_chat_path(chats(:leo_bao))
    assert_select ".live-call-button"

    kids(:leo).update!(live_calls_on: false)
    get call_chat_path(chats(:leo_bao))
    assert_select ".live-call-button", count: 0
  end

  test "every line of the call is saved for the parent, and a serious one ends the call" do
    sign_in_as_kid kids(:leo)

    post line_chat_live_call_path(chats(:leo_bao)), params: { role: "user", text: "let's talk about space" }, as: :json
    assert_not response.parsed_body["stop"]
    assert_equal "let's talk about space", chats(:leo_bao).messages.order(:created_at).last.content

    serious = ->(*_args, **_options) { { "level" => "serious", "parent_note" => "Leo said he wants to run away." } }
    with_fake_method(Guardian, :check, serious) do
      assert_difference("SafetyAlert.count", 1) do
        post line_chat_live_call_path(chats(:leo_bao)), params: { role: "user", text: "I'm running away" }, as: :json
      end
    end
    assert response.parsed_body["stop"]
    assert_equal "grown_up", chats(:leo_bao).messages.order(:created_at).last.safety
  end

  test "a friend's line that fails the check ends the call" do
    sign_in_as_kid kids(:leo)

    with_fake_method(SafetyCheck, :answer_ok?, ->(_text) { false }) do
      post line_chat_live_call_path(chats(:leo_bao)), params: { role: "assistant", text: "something bad" }, as: :json
    end

    assert response.parsed_body["stop"]
    assert_equal "replaced", chats(:leo_bao).messages.order(:created_at).last.safety
  end

  test "a friend's line is only saved once it passed the check" do
    sign_in_as_kid kids(:leo)

    post line_chat_live_call_path(chats(:leo_bao)), params: { role: "assistant", text: "Frogs can jump far!" }, as: :json

    assert_not response.parsed_body["stop"]
    last = chats(:leo_bao).messages.order(:created_at).last
    assert_equal ["assistant", "Frogs can jump far!", nil], [last.role, last.content, last.safety]
  end

  test "if the Guardian can't check what the child said, the call ends (it fails closed)" do
    sign_in_as_kid kids(:leo)

    with_fake_method(Guardian, :check, ->(*_args, **_options) {}) do
      post line_chat_live_call_path(chats(:leo_bao)), params: { role: "user", text: "hello" }, as: :json
    end

    assert response.parsed_body["stop"]
  end

  test "Mia can't use Leo's call" do
    sign_in_as_kid kids(:mia)

    post line_chat_live_call_path(chats(:leo_bao)), params: { role: "user", text: "hi" }, as: :json

    assert_response :not_found
  end
end
