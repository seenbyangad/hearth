require "test_helper"
require "turbo/broadcastable/test_helper"

# Version 6, "Talk out loud": the 🎤 button, and "🔊 Listen" on every answer
class VoiceTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper

  # Instead of calling OpenAI, "speaking" writes a tiny pretend mp3
  def fake_speak
    ->(_text, mentor:, path:) { File.binwrite(path, "ID3 pretend mp3") && path }
  end

  test "every answer is recorded for its Listen button; it talks back by itself only when the child talked" do
    sign_in_as_kid kids(:leo)

    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Roar!") }) do
      # Typed: the answer waits for the Listen button
      assert_enqueued_with(job: ReadAloudJob, args: ->(args) { args.last[:talk_back] == false }) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "hi" }, spoken: "" }, as: :turbo_stream
      end
      # Said with the 🎤: the friend talks back
      assert_enqueued_with(job: ReadAloudJob, args: ->(args) { args.last[:talk_back] == true }) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "hi" }, spoken: "1" }, as: :turbo_stream
      end
    end
  end

  test "ReadAloudJob saves the mp3 and shows a Listen button (that plays by itself to talk back)" do
    reply = messages(:bao_reply)

    broadcasts = capture_turbo_stream_broadcasts(reply.chat) do
      with_fake_method(Voice, :speak, fake_speak) do
        ReadAloudJob.perform_now(reply, talk_back: true)
      end
    end

    assert reply.audio.attached?
    assert_equal "audio/mpeg", reply.audio.content_type
    assert_includes broadcasts.first.to_html, "Listen"
    assert_includes broadcasts.first.to_html, 'data-speaker-autoplay-value="true"'
  end

  test "if reading aloud fails, nothing breaks" do
    with_fake_method(Voice, :speak, ->(*_args, **_options) { raise "no internet" }) do
      ReadAloudJob.perform_now(messages(:bao_reply))
    end

    assert_not messages(:bao_reply).audio.attached?
  end

  test "actions in *asterisks* are not read aloud, but **bold** words are" do
    assert_equal "Hi Mia! I love frogs.", Voice.words_to_say("*waves* Hi Mia! I love **frogs**.")
  end

  test "the microphone: a recording goes in, the words come out" do
    sign_in_as_kid kids(:leo)
    recording = Rack::Test::UploadedFile.new(StringIO.new("pretend webm"), "audio/webm", original_filename: "recording")

    with_fake_method(Voice, :listen, ->(path) { path.end_with?(".webm") ? "Tell me a story" : "wrong file ending" }) do
      post chat_transcriptions_path(chats(:leo_bao)), params: { audio: recording }
    end

    assert_response :success
    assert_equal "Tell me a story", response.parsed_body["text"]
  end

  test "the microphone: silence gets a friendly 'try again'" do
    sign_in_as_kid kids(:leo)
    recording = Rack::Test::UploadedFile.new(StringIO.new("pretend webm"), "audio/webm", original_filename: "recording")

    with_fake_method(Voice, :listen, ->(_path) { "" }) do
      post chat_transcriptions_path(chats(:leo_bao)), params: { audio: recording }
    end

    assert_response :unprocessable_entity
    assert_match "Try again", response.parsed_body["error"]
  end

  test "the microphone only works in your own chats" do
    sign_in_as_kid kids(:mia)
    recording = Rack::Test::UploadedFile.new(StringIO.new("pretend webm"), "audio/webm", original_filename: "recording")

    post chat_transcriptions_path(chats(:leo_bao)), params: { audio: recording }

    assert_response :not_found
  end

  test "the 🎤 button sits in the message box, and there are no other buttons to work out" do
    sign_in_as_kid kids(:leo)

    get chat_path(chats(:leo_bao))

    assert_select "#message_form .mic-button[data-controller='recorder']", text: /Talk/
    assert_select "#message_form input[name='spoken']"
    assert_select ".chat-header form", count: 0
  end

  test "little children (4 to 6) get the same chat as everyone" do
    sign_in_as_kid kids(:mia)

    post mentor_chats_path(mentors(:pepper))

    assert_redirected_to chat_path(Chat.find_by(kid: kids(:mia), mentor: mentors(:pepper)))
  end
end
