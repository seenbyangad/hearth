class MessagesController < ApplicationController
  before_action :require_kid

  def create
    @chat = current_kid.chats.find(params[:chat_id])

    @message = Message.new(message_params)
    @message.chat = @chat
    @message.role = "user"

    if @message.save
      # Saving the message shows it on the chat page straight away (see app/models/message.rb)
      @chat.update(title: @message.content.truncate(50)) if @chat.messages.count == 1

      stream_mentor_reply

      # In the background: 3 quick reply buttons for the user's next message (see app/jobs/quick_replies_job.rb)
      QuickRepliesJob.perform_later(@reply) if @reply&.content.present? && @reply_worked

      # In the background: does the mentor need to remember something from this message? (see app/jobs/remember_job.rb)
      RememberJob.perform_later(@message)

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

  # What this mentor remembers about the user (the newest 20), written as a sentence for the AI
  def memories_for_instructions
    memories = current_kid.memories.where(mentor: @chat.mentor).order(created_at: :desc).limit(20)
    if memories.empty?
      # Without this, mentors sometimes make up memories when asked "what do you remember about me?"
      return "You don't remember anything about #{current_kid.name} from earlier conversations yet. " \
             "If they ask, say honestly that you're still getting to know them, and never make up memories."
    end

    "Things you remember about #{current_kid.name} from earlier conversations " \
      "(use them naturally when they help, don't list them): #{memories.map(&:content).join('; ')}."
  end

  # Asks the AI and shows its reply word by word on the chat page
  def stream_mentor_reply
    # An empty mentor message: it shows up as the typing dots
    @reply = Message.create(role: "assistant", content: "", chat: @chat)

    # gpt-5.4-mini: OpenAI asks apps for children to use its newest models (and it's fast: about 0.7 seconds)
    llm_chat = RubyLLM.chat(model: "gpt-5.4-mini")

    # Hearth's rules for children come first and last, around the friend's personality (see app/models/kid_rules.rb)
    llm_chat.with_instructions(
      KidRules.instructions(mentor: @chat.mentor, kid: current_kid, memories: memories_for_instructions)
    )

    # A character's first message starts the conversation (the AI also copies its voice from it)
    llm_chat.add_message(role: :assistant, content: @chat.mentor.greeting) if @chat.mentor.greeting.present?

    # The whole conversation so far, so the mentor remembers what was said in this chat
    # (empty messages are skipped, like the typing dots we just made)
    @chat.messages.order(:created_at).each do |message|
      next if message.content.blank?

      llm_chat.add_message(role: message.role.to_sym, content: message.content)
    end

    # The AI sends its answer in small pieces ("chunks"). We add each piece and redraw the bubble.
    llm_chat.complete do |chunk|
      # Skip pieces with no text (careful: a piece can be just a space, and we need to keep those)
      next if chunk.content.nil? || chunk.content.empty?

      @reply.content += chunk.content
      @reply.broadcast_update
    end

    @reply.save
    @reply_worked = true
  rescue StandardError => e # any problem (no internet, wrong API key, AI down...)
    Rails.logger.error("AI error: #{e.class} - #{e.message}")
    # Something went wrong: replace the typing dots with a short apology
    if @reply
      @reply.update(content: "Sorry, I couldn't answer just now. Please try again in a moment.")
      @reply.broadcast_update
    end
  end
end
