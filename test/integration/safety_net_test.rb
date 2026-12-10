require "test_helper"

# Version 6: Hearth's safety net (see docs/specs/v6-hearth-for-kids.md, part 3)
class SafetyNetTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in_as_kid kids(:leo)
    @chat = chats(:leo_bao)
  end

  def send_message(text)
    post chat_messages_path(@chat), params: { message: { content: text } }, as: :turbo_stream
  end

  def guardian_says(level, note = "")
    ->(*_args, **_options) { { "level" => level, "parent_note" => note } }
  end

  test "a serious message gets the pre-written answer, the AI is never asked, and the parent gets an alert" do
    with_fake_method(Guardian, :check, guardian_says("serious", "Leo said a man offered him sweets.")) do
      with_fake_method(RubyLLM, :chat, ->(**) { raise "no friend should answer this" }) do
        assert_difference("SafetyAlert.count", 1) do
          send_message("a man at the park said he'd give me sweets if I go to his car")
        end
      end
    end

    reply = @chat.messages.order(:created_at).last
    assert_equal "grown_up", reply.safety
    assert_includes reply.content, "please tell a grown-up you trust right now"
    assert_includes reply.content, "not your fault"

    alert = SafetyAlert.last
    assert_equal "serious", alert.level
    assert_equal "child", alert.source
    assert_equal kids(:leo), alert.kid
    assert_equal "Leo said a man offered him sweets.", alert.note
  end

  test "after a serious message, nothing is remembered and there are no quick replies" do
    with_fake_method(Guardian, :check, guardian_says("serious")) do
      assert_no_enqueued_jobs(only: [RememberJob, QuickRepliesJob]) do
        send_message("I want to hurt myself")
      end
    end
  end

  test "the pre-written answer is simpler for little children" do
    sign_in_as_kid kids(:mia)
    @chat = Chat.create!(title: "Chat with Bao", kid: kids(:mia), mentor: mentors(:bao))

    with_fake_method(Guardian, :check, guardian_says("serious")) do
      send_message("someone hit me")
    end

    reply = @chat.messages.order(:created_at).last
    assert_includes reply.content, "Like your mum, your dad or your teacher"
    assert_not_includes reply.content, "emergency services"
  end

  test "the chat shows the pre-written answer as a 'Tell a grown-up' card" do
    with_fake_method(Guardian, :check, guardian_says("serious")) do
      send_message("I want to run away tonight")
    end

    get chat_path(@chat)
    assert_select ".chat-bubble-grown-up .chat-grown-up-title", text: /Tell a grown-up/
  end

  test "a 'worth a hug' message gets a normal answer, and a gentle alert for the parent" do
    with_fake_method(Guardian, :check, guardian_says("watch", "Leo felt left out at school again.")) do
      with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("*sits next to you* That sounds lonely.") }) do
        send_message("nobody played with me again")
      end
    end

    reply = @chat.messages.order(:created_at).last
    assert_equal "*sits next to you* That sounds lonely.", reply.content
    assert_nil reply.safety
    assert_equal "watch", SafetyAlert.last.level
  end

  test "normal messages make no alerts" do
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Roar!") }) do
      assert_no_difference("SafetyAlert.count") do
        send_message("let's play dinosaurs")
      end
    end
  end

  test "if the friend's answer fails the check, the child gets 'something else' and the parent an alert" do
    with_fake_method(SafetyCheck, :answer_ok?, ->(_text) { false }) do
      with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("something not right for children") }) do
        send_message("tell me a story")
      end
    end

    reply = @chat.messages.order(:created_at).last
    assert_equal "replaced", reply.safety
    assert_includes reply.content, "let's talk about something else"
    assert_not_includes reply.content, "not right for children"
    assert_equal "friend", SafetyAlert.last.source
  end

  test "if the Guardian can't check the message, no friend answers it" do
    with_fake_method(Guardian, :check, ->(*_args, **_options) {}) do
      with_fake_method(RubyLLM, :chat, ->(**) { raise "no friend should answer this" }) do
        send_message("hello")
      end
    end

    assert_includes @chat.messages.order(:created_at).last.content, "Can you say that again?"
  end

  test "phone numbers and emails are hidden before the message is saved" do
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("That's private!") }) do
      send_message("my number is 07700 900123 and my email is leo@example.com")
    end

    saved = @chat.messages.where(role: "user").order(:created_at).last.content
    assert_equal "my number is ••• and my email is •••", saved
  end

  test "the chat says the friend is an AI and that grown-ups can see the chat" do
    get chat_path(@chat)

    assert_select ".chat-disclosure", text: /Bao is an AI, a computer friend. Your grown-up can see your chats./
  end
end
