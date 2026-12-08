# Runs in the background after each friend answer (version 6, "Talk out loud").
# Makes an mp3 of the answer in the friend's own voice, saves it with the message,
# and swaps the bubble for one with a 🔊 button that starts playing straight away.
# The answer was already checked by the safety net, so the child never hears anything unchecked.
class ReadAloudJob < ApplicationJob
  queue_as :default

  def perform(message)
    return if message.content.blank? || message.audio.attached?

    Tempfile.create(["answer", ".mp3"]) do |file|
      Voice.speak(message.content, mentor: message.chat.mentor, path: file.path)
      message.audio.attach(io: File.open(file.path), filename: "answer-#{message.id}.mp3", content_type: "audio/mpeg")
    end

    # autoplay: true only for this live update (opening the chat later doesn't play every answer again)
    message.broadcast_update(autoplay: true)
  rescue StandardError => e
    # If this fails, the chat still works: the answer just isn't read aloud this time
    Rails.logger.error("Read aloud error: #{e.class} - #{e.message}")
  end
end
