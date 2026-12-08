# The big microphone button (version 6, "Talk out loud").
# The browser records the child, sends the recording here, and gets back the words they said.
# Then the page sends those words like a typed message (see recorder_controller.js),
# so they go through exactly the same safety net.
class TranscriptionsController < ApplicationController
  before_action :require_kid

  # Recordings bigger than this are not a child saying a sentence (about 5 minutes of audio)
  MAX_SIZE = 5.megabytes

  # The kinds of recordings browsers make (Chrome: webm, Safari: mp4), and the file ending OpenAI expects
  EXTENSIONS = { "audio/webm" => ".webm", "audio/mp4" => ".mp4", "audio/ogg" => ".ogg",
                 "audio/mpeg" => ".mp3", "audio/wav" => ".wav", "audio/x-m4a" => ".m4a" }.freeze

  def create
    current_kid.friend_chats.find(params[:chat_id]) if params[:chat_id] # only in your own chats
    audio = params[:audio]

    if audio.blank? || audio.size > MAX_SIZE
      render json: { error: "I didn't catch that. Try again!" }, status: :unprocessable_entity
      return
    end

    # "audio/webm;codecs=opus" becomes "audio/webm"
    extension = EXTENSIONS[audio.content_type.to_s.split(";").first] || ".webm"

    # OpenAI needs the right file ending, so we copy the recording to a file that has one
    text = Tempfile.create(["recording", extension]) do |file|
      file.binmode
      file.write(audio.read)
      file.flush
      Voice.listen(file.path)
    end

    if text.blank?
      render json: { error: "I didn't hear any words. Try again!" }, status: :unprocessable_entity
    else
      render json: { text: text.first(1000) }
    end
  rescue ActiveRecord::RecordNotFound
    raise
  rescue StandardError => e
    Rails.logger.error("Transcription error: #{e.class} - #{e.message}")
    render json: { error: "My ears aren't working right now. Try typing instead!" }, status: :service_unavailable
  end
end
