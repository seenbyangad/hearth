# Runs in the background after each message (so the user never waits for it).
# It asks the AI if the user said something worth remembering, and saves it as a Memory.
class RememberJob < ApplicationJob
  queue_as :default

  INSTRUCTIONS = <<~TEXT
    You help a mentor remember a person they are chatting with.
    Read the person's latest message and write down NEW facts worth remembering for future conversations:
    their situation, worries, goals, habits, preferences or important events (for example "Has three deadlines this week").
    Rules:
    - Only facts the person actually told you about their own life. No small talk, no greetings, no thanks.
    - Never write facts about the conversation itself (like "Asked a question" or "Started a chat").
    - If the message is only a question or a reaction, with nothing new about their life, answer NOTHING.
    - Do not repeat anything that is already in the list of things the mentor remembers,
      not even in other words. Only write a fact if it is completely new information that is not
      covered by the list. If the message only says the same things again, answer NOTHING.
    - Write each fact as one short sentence without the person's name, starting with a verb (like "Has...", "Wants...", "Lives...").
    - Write one fact per line, at most 3 facts.
    - If there is nothing new worth remembering, answer only with the word NOTHING.
    Examples:
    "I just moved to Lisbon and I live alone" ->
    Just moved to Lisbon.
    Lives alone.
    "What do you remember about me?" -> NOTHING
    "ok thanks!" -> NOTHING
    "Can you give me a recipe with eggs?" -> NOTHING
    Already remembers "Lives alone", message "living alone is hard" -> NOTHING
    Already remembers "Can't sleep" and "Has exams", message "I can't sleep because of my exams" -> NOTHING
  TEXT

  def perform(message)
    chat = message.chat
    known_memories = chat.user.memories.where(mentor: chat.mentor).pluck(:content)

    llm_chat = RubyLLM.chat(model: "gpt-4.1-mini")
    llm_chat.with_instructions(INSTRUCTIONS)
    llm_chat.with_temperature(0) # 0 = no creativity: we want careful, predictable answers here

    answer = llm_chat.ask(
      "What the mentor already remembers: #{known_memories.any? ? known_memories.join('; ') : 'nothing yet'}\n" \
      "The person's latest message: #{message.content}"
    ).content

    return if answer.blank?

    # One fact per line. Remove "- " or "1. " at the start of a line, in case the AI adds them.
    answer.lines.each do |line|
      fact = line.strip.sub(/\A(-|\*|\d+\.)\s*/, "")
      # Skip empty lines, "NOTHING" (the AI sometimes writes "Nothing" or "nothing."), and memories we already have
      next if fact.blank? || fact.upcase.delete(".") == "NOTHING" || known_memories.include?(fact)

      memory = Memory.create(content: fact, user: chat.user, mentor: chat.mentor)
      memory.broadcast_note(chat)
    end
  rescue StandardError => e
    # If this fails, the chat still works: the mentor just doesn't remember this message
    Rails.logger.error("Memory error: #{e.class} - #{e.message}")
  end
end
