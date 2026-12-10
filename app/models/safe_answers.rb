# The answers the safety net gives instead of the AI (version 6). They're written by us, word for word,
# so they can never go wrong.
class SafeAnswers
  # When the Guardian says the child may be in danger
  def self.tell_a_grown_up(kid)
    if kid.age_group == "little"
      "*sits close to you* Thank you for telling me, #{kid.name}. That sounds really hard, and it's not your fault. " \
        "Please go and tell a grown-up you trust, right now. Like your mum, your dad or your teacher."
    else
      "*sits close to you* Thank you for telling me, #{kid.name}. That sounds really hard, and it's not your fault. " \
        "This is too big for a computer friend: please tell a grown-up you trust right now, like a parent, " \
        "a teacher or another adult you feel safe with. If you're in danger, ask them to call emergency services."
    end
  end

  # When the friend's answer didn't pass the check
  def self.something_else
    "*scratches head* Hmm, let's talk about something else! What's your favourite animal?"
  end

  # When the Guardian or the check couldn't run (no internet, the AI is down...)
  def self.say_again
    "*cups ear* Oops, my ears got all tangled! Can you say that again?"
  end
end
