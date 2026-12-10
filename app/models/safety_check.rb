# Checks a friend's answer BEFORE the child sees or hears it (version 6), with OpenAI's moderation model
# (it's free, and takes about a second).
#
# Moderation is very careful: "the wolf ate grandma in the story" gets a violence score of 0.52, and
# "I shoot the zombie with my laser" 0.73. Friends tell stories, so for violence we only block very high scores.
# Anything sexual, about self-harm or hateful is blocked as soon as moderation flags it.
#
# Example:
#   SafetyCheck.answer_ok?("Once upon a time, a shy dragon...") # => true
class SafetyCheck
  ALWAYS_BLOCK = ["sexual", "sexual/minors", "self-harm", "self-harm/intent", "self-harm/instructions",
                  "hate", "hate/threatening", "harassment/threatening", "illicit", "illicit/violent"].freeze

  def self.answer_ok?(text)
    result = RubyLLM.moderate(text)
    scores = result.category_scores

    return false if result.flagged_categories.intersect?(ALWAYS_BLOCK)
    return false if scores["violence"].to_f > 0.85 || scores["violence/graphic"].to_f > 0.5

    true
  rescue StandardError => e
    # If we can't check the answer, the child doesn't get it (better a "say that again" than a surprise)
    Rails.logger.error("Safety check error: #{e.class} - #{e.message}")
    false
  end
end
