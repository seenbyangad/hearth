require "test_helper"

class MessagesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in_as_kid kids(:leo)
  end

  test "sending a message saves it and the friend's reply" do
    fake_ai = FakeLLMChat.new("Breathe in for 4 seconds.")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "I can't sleep" } }, as: :turbo_stream
    end

    # "No content": the page keeps its message box, so anything typed while the mentor replied isn't wiped
    assert_response :no_content
    reply = chats(:leo_bao).messages.order(:created_at).last
    assert_equal "assistant", reply.role
    assert_equal "Breathe in for 4 seconds.", reply.content
  end

  test "with the friend's 3rd answer comes the picture book offer (Leo's chat already has 1 answer)" do
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("And then the dragon smiled.") }) do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "A dragon!" } }, as: :turbo_stream
      assert_not chats(:leo_bao).messages.order(:created_at).last.offers_book # the 2nd answer

      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "A happy one" } }, as: :turbo_stream
      assert chats(:leo_bao).messages.order(:created_at).last.offers_book # the 3rd answer
    end

    get chat_path(chats(:leo_bao))
    assert_select ".book-offer form[action='#{chat_books_path(chats(:leo_bao))}']", count: 1
    assert_select ".book-offer", text: /picture book/
  end

  test "the mentor gets the whole conversation and what it remembers" do
    fake_ai = FakeLLMChat.new("Okay.")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "Hi" } }, as: :turbo_stream
    end

    assert_includes fake_ai.instructions, "You are Bao"
    assert_includes fake_ai.instructions, "Has a spelling test on Friday."
    assert_equal ["I have three deadlines this week.", "That sounds like a lot. Let's take one small step.", "Hi"],
                 fake_ai.messages.map { |message| message[:content] }
  end

  test "a mentor with no memories of me is told so, so it doesn't make any up" do
    sign_in_as_kid kids(:zoe) # Sam hasn't told Bao anything yet
    fake_ai = FakeLLMChat.new("Okay.")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      post chat_messages_path(chats(:zoe_bao)), params: { message: { content: "What do you remember about me?" } },
                                                as: :turbo_stream
    end

    assert_includes fake_ai.instructions, "You don't remember anything about"
    assert_includes fake_ai.instructions, "never make up memories"
  end

  test "after the reply, a background job checks what to remember" do
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Okay.") }) do
      assert_enqueued_with(job: RememberJob) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "I live alone" } }, as: :turbo_stream
      end
    end
  end

  test "if the AI fails, the mentor says sorry" do
    broken_ai = ->(**) { raise RubyLLM::Error, "AI is down" }

    with_fake_method(RubyLLM, :chat, broken_ai) do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "Hello?" } }, as: :turbo_stream
    end

    reply = chats(:leo_bao).messages.order(:created_at).last
    assert_match "Sorry, I couldn't answer", reply.content
  end

  test "an empty message is not sent" do
    assert_no_difference("Message.count") do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "" } }, as: :turbo_stream
    end

    assert_response :unprocessable_entity
  end

  test "I can't send a message in someone else's chat" do
    assert_no_difference("Message.count") do
      post chat_messages_path(chats(:zoe_bao)), params: { message: { content: "Hi" } }, as: :turbo_stream
    end

    assert_response :not_found
  end

  test "a character's first message is sent to the AI as the start of the conversation" do
    olive = mentors(:olive)
    olive.update!(greeting: "*yawns* Oh, hello there.")
    chat = Chat.create!(title: "Chat with Olive", kid: kids(:leo), mentor: olive)
    fake_ai = FakeLLMChat.new("Hoo!")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      post chat_messages_path(chat), params: { message: { content: "Hi Olive" } }, as: :turbo_stream
    end

    assert_equal({ role: :assistant, content: "*yawns* Oh, hello there." }, fake_ai.messages.first)
    assert_equal({ role: :user, content: "Hi Olive" }, fake_ai.messages.second)
  end

  test "after a reply, a background job writes the quick reply buttons" do
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Okay.") }) do
      assert_enqueued_with(job: QuickRepliesJob) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "Hi" } }, as: :turbo_stream
      end
    end
  end

  test "no quick replies when the mentor couldn't answer" do
    with_fake_method(RubyLLM, :chat, ->(**) { raise RubyLLM::Error, "AI is down" }) do
      post chat_messages_path(chats(:leo_bao)), params: { message: { content: "Hello?" } }, as: :turbo_stream
    end

    assert_no_enqueued_jobs only: QuickRepliesJob
  end
end
