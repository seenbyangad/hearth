# Turns a friend's answer into speech, and a child's recording into words (version 6, "Talk out loud").
# See docs/specs/v6-hearth-for-kids.md, part 4.
class Voice
  # The voice and way of speaking for characters children make (village friends have their own, see db/seeds.rb)
  DEFAULT_VOICE = "coral"
  DEFAULT_STYLE = "Speak in a warm, playful, friendly voice, like a kind cartoon character talking to a child."

  # "*waves* Hi Mia! I love **frogs**." is read as "Hi Mia! I love frogs."
  # (actions in asterisks are shown in the bubble, but not read aloud)
  def self.words_to_say(text)
    text.to_s.gsub(/\*\*(.+?)\*\*/, '\1').gsub(/\*[^*]+\*/, "").squeeze(" ").strip
  end

  # Makes an mp3 of the answer and returns the path of the file (about 1.3 seconds).
  # gpt-4o-mini-tts can follow "instructions" about how to speak, so each friend sounds different.
  def self.speak(text, mentor:, path:)
    speech = RubyLLM.speak(words_to_say(text), model: "gpt-4o-mini-tts",
                                               voice: mentor.voice.presence || DEFAULT_VOICE,
                                               format: "mp3",
                                               provider_options: { instructions: mentor.voice_style.presence || DEFAULT_STYLE })
    speech.save(path)
    path
  end

  # Turns what the child said into words (about half a second)
  def self.listen(audio_path)
    RubyLLM.transcribe(audio_path, model: "gpt-4o-mini-transcribe", language: "en").text.to_s.strip
  end
end
