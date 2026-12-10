require "test_helper"
require "turbo/broadcastable/test_helper"

class QuickRepliesJobTest < ActiveJob::TestCase
  # assert_turbo_stream_broadcasts: checks what was sent live to the chat page
  include Turbo::Broadcastable::TestHelper

  setup do
    @reply = messages(:bao_reply) # Bao's newest reply in Angad's chat
  end

  test "saves 3 short quick replies and shows them live" do
    answer = { replies: [" Give me a tiny step ", "", "I feel better", "Why breathing?", "A fourth one"] }.to_json
    fake_ai = FakeLLMChat.new(answer)

    assert_turbo_stream_broadcasts chats(:leo_bao), count: 1 do
      with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
        QuickRepliesJob.perform_now(@reply)
      end
    end

    assert_equal ["Give me a tiny step", "I feel better", "Why breathing?"], @reply.reload.quick_replies
    # The AI reads the person's message and the reply, inside tags
    assert_includes fake_ai.messages.last[:content], "<person>I have three deadlines this week.</person>"
    assert_includes fake_ai.messages.last[:content], "<mentor>Bao: That sounds like a lot."
  end

  test "buttons that fail the answer check are never shown" do
    fake_ai = FakeLLMChat.new({ replies: ["Tell me more", "Something bad"] }.to_json)

    assert_turbo_stream_broadcasts chats(:leo_bao), count: 0 do
      with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
        with_fake_method(SafetyCheck, :answer_ok?, ->(text) { !text.include?("bad") }) do
          QuickRepliesJob.perform_now(@reply)
        end
      end
    end

    assert_empty @reply.reload.quick_replies.to_a
  end

  test "doesn't show them if I already sent another message" do
    Message.create!(role: "user", content: "Actually, never mind", chat: chats(:leo_bao))
    fake_ai = FakeLLMChat.new({ replies: ["Give me a tiny step"] }.to_json)

    assert_turbo_stream_broadcasts chats(:leo_bao), count: 0 do
      with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
        QuickRepliesJob.perform_now(@reply)
      end
    end
  end

  test "if the AI fails, nothing breaks and there are no buttons" do
    with_fake_method(RubyLLM, :chat, ->(**) { raise RubyLLM::Error, "AI is down" }) do
      QuickRepliesJob.perform_now(@reply)
    end

    assert_equal [], @reply.reload.quick_replies
  end
end
