require "test_helper"
require "turbo/broadcastable/test_helper"

# Version 6, "Talk out loud": the microphone, answers read aloud, and the call screen
class VoiceTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper

  # Instead of calling OpenAI, "speaking" writes a tiny pretend mp3
  def fake_speak
    ->(_text, mentor:, path:) { File.binwrite(path, "ID3 pretend mp3") && path }
  end

  test "after an answer, a background job reads it aloud (only when voice is on)" do
    sign_in_as_kid kids(:leo)

    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Roar!") }) do
      assert_enqueued_with(job: ReadAloudJob) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "hi" } }, as: :turbo_stream
      end
    end

    kids(:leo).update!(voice_on: false)
    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Roar!") }) do
      assert_no_enqueued_jobs(only: ReadAloudJob) do
        post chat_messages_path(chats(:leo_bao)), params: { message: { content: "hi" } }, as: :turbo_stream
      end
    end
  end

  test "ReadAloudJob saves the mp3 and shows a 🔊 button that plays by itself" do
    reply = messages(:bao_reply)

    with_fake_method(Voice, :speak, fake_speak) do
      assert_turbo_stream_broadcasts reply.chat, count: 1 do
        ReadAloudJob.perform_now(reply)
      end
    end

    assert reply.audio.attached?
    assert_equal "audio/mpeg", reply.audio.content_type
    broadcast = capture_turbo_stream_broadcasts(reply.chat) { reply.broadcast_update(autoplay: true) }.first
    assert_includes broadcast.to_html, 'data-speaker-autoplay-value="true"'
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

  test "the chat page has the microphone and a Call button" do
    sign_in_as_kid kids(:leo)

    get chat_path(chats(:leo_bao))

    assert_select ".mic-button[data-controller='recorder']"
    assert_select "a[href='#{call_chat_path(chats(:leo_bao))}']", text: /Call/
  end

  test "the call screen: a big friend, a big microphone, and the friend's hello is recorded once" do
    sign_in_as_kid kids(:leo)
    bao = mentors(:bao)
    bao.update!(greeting: "*waves* Hi friend!")

    with_fake_method(Voice, :speak, fake_speak) do
      get call_chat_path(chats(:leo_bao))
    end

    assert_response :success
    assert_select ".call-name", text: "Bao"
    assert_select ".mic-button.mic-button-big"
    assert bao.reload.greeting_audio.attached?

    # The second call doesn't record it again
    with_fake_method(Voice, :speak, ->(*_args, **_options) { raise "should not record again" }) do
      get call_chat_path(chats(:leo_bao))
    end
    assert_response :success
  end

  test "little children (4 to 6) go straight to the call screen" do
    sign_in_as_kid kids(:mia)

    with_fake_method(Voice, :speak, fake_speak) do
      post mentor_chats_path(mentors(:pepper))
    end

    assert_redirected_to call_chat_path(Chat.find_by(kid: kids(:mia), mentor: mentors(:pepper)))
  end
end
