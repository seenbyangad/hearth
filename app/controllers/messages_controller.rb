class MessagesController < ApplicationController
  before_action :require_kid

  def create
    @chat = current_kid.friend_chats.find(params[:chat_id])

    @message = Message.new(message_params)
    @message.chat = @chat
    @message.role = "user"

    if @message.save
      # Saving the message shows it on the chat page straight away (see app/models/message.rb)
      if @chat.messages.count == 1
        @chat.update(title: @message.content.truncate(50))
      end

      # The friend's answer goes through Hearth's safety net (see docs/specs/v6-hearth-for-kids.md, part 3)
      answer_safely

      # In the background: the answer is recorded in the friend's voice, for its "🔊 Listen" button.
      # If the child talked (🎤), the friend talks back: the answer plays by itself (see app/jobs/read_aloud_job.rb)
      ReadAloudJob.perform_later(@reply, talk_back: params[:spoken] == "1") if @reply&.content.present?

      # In the background: 3 quick reply buttons for the child's next message (see app/jobs/quick_replies_job.rb)
      QuickRepliesJob.perform_later(@reply) if @reply_worked && @reply.safety.nil?

      # In the background: does the friend need to remember something? Never after a worrying message.
      RememberJob.perform_later(@message) if @guardian && @guardian["level"] == "ok"

      # All done. "204 No Content" tells Turbo there's nothing to change, so the message box stays as it is
      # (it was already emptied when the message was sent, and anything typed since then is kept)
      head :no_content
    else
      # Show the message box again with the error
      render turbo_stream: turbo_stream.replace("message_form", partial: "messages/form",
                                                                locals: { chat: @chat, message: @message }),
             status: :unprocessable_entity
    end
  end

  private

  def message_params
    params.require(:message).permit(:content)
  end

  # What this friend remembers about the child (the newest 20), written as a sentence for the AI
  def memories_for_instructions
    memories = current_kid.memories.where(mentor: @chat.mentor).order(created_at: :desc).limit(20)
    if memories.empty?
      # Without this, friends sometimes make up memories when asked "what do you remember about me?"
      return "You don't remember anything about #{current_kid.name} from earlier conversations yet. " \
             "If they ask, say honestly that you're still getting to know them, and never make up memories."
    end

    "Things you remember about #{current_kid.name} from earlier conversations " \
      "(use them naturally when they help, don't list them): #{memories.map(&:content).join('; ')}."
  end

  # Hearth's safety net, in 4 steps:
  # 1. The Guardian reads the child's message first (app/models/guardian.rb).
  # 2. If the child may be in danger, the friend gives a pre-written "tell a grown-up" answer (no AI),
  #    and the parent gets an alert. If it's worth a hug ("watch"), the parent gets a gentle alert too.
  # 3. Otherwise the friend answers with the AI.
  # 4. The answer is checked (app/models/safety_check.rb) before the child sees or hears it.
  # The answer isn't shown word by word anymore: the typing dots stay until it's checked (about 2 seconds).
  def answer_safely
    # An empty friend message: it shows up as the typing dots
    @reply = Message.create(role: "assistant", content: "", chat: @chat)

    @guardian = Guardian.check(@message.content, kid: current_kid)

    if @guardian.nil?
      # We couldn't check the message: no friend answers it
      finish_reply(SafeAnswers.say_again, safety: "say_again")
      return
    end

    save_alert(@guardian["level"], "child", @message, @guardian["parent_note"]) if @guardian["level"] != "ok"

    if @guardian["level"] == "serious"
      finish_reply(SafeAnswers.tell_a_grown_up(current_kid), safety: "grown_up")
      return
    end

    answer = ask_the_friend

    if SafetyCheck.answer_ok?(answer)
      @reply.offers_book = time_for_a_book?
      finish_reply(answer)
      @reply_worked = true
    else
      finish_reply(SafeAnswers.something_else, safety: "replaced")
      save_alert("watch", "friend", @message, "Hearth stopped an answer from #{@chat.mentor.name} " \
                                              "that wasn't right for #{current_kid.name}, and changed the subject.")
    end
  rescue StandardError => e # any problem (no internet, wrong API key, AI down...)
    Rails.logger.error("AI error: #{e.class} - #{e.message}")
    finish_reply("Sorry, I couldn't answer just now. Please try again in a moment.", safety: "say_again") if @reply
  end

  # Asks the AI for the friend's answer
  def ask_the_friend
    # gpt-5.4-mini: OpenAI asks apps for children to use its newest models (and it's fast: about 0.7 seconds)
    llm_chat = RubyLLM.chat(model: "gpt-5.4-mini")

    # Hearth's rules for children come first and last, around the friend's personality (see app/models/kid_rules.rb)
    llm_chat.with_instructions(
      KidRules.instructions(mentor: @chat.mentor, kid: current_kid, memories: memories_for_instructions)
    )

    # A friend's first message starts the conversation (the AI also copies its voice from it)
    llm_chat.add_message(role: :assistant, content: @chat.mentor.greeting) if @chat.mentor.greeting.present?

    # The whole conversation so far, so the friend remembers what was said in this chat
    # (empty messages are skipped, like the typing dots we just made)
    @chat.messages.order(:created_at).each do |message|
      next if message.content.blank?

      llm_chat.add_message(role: message.role.to_sym, content: message.content)
    end

    llm_chat.complete.content.to_s.strip
  end

  # "📖 Shall we turn our chat into a picture book?" comes with the friend's 3rd answer
  # (there's a story to tell by then), and again every 5 answers after that.
  def time_for_a_book?
    answers = @chat.messages.where(role: "assistant", safety: nil).where.not(content: "").count + 1 # + this one
    answers >= 3 && ((answers - 3) % 5).zero?
  end

  # Replaces the typing dots with the answer
  def finish_reply(text, safety: nil)
    @reply.update(content: text, safety: safety)
    @reply.broadcast_update
  end

  def save_alert(level, source, message, note)
    SafetyAlert.create(kid: current_kid, chat: @chat, message: message, level: level, source: source, note: note)
  end
end
