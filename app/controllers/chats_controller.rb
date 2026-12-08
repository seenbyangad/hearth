class ChatsController < ApplicationController
  # Chats are for the child who is playing (kid mode, see app/controllers/application_controller.rb)
  before_action :require_kid, except: [:destroy]
  before_action :require_parent_mode, only: [:destroy]

  def index
    # The chat with the newest message comes first (a new message updates the chat's updated_at)
    @chats = current_kid.friend_chats.includes(:mentor).order(updated_at: :desc)
  end

  def show
    @chat = current_kid.friend_chats.find(params[:id])

    @message = Message.new
  end

  # The call screen: talk out loud with a big microphone (version 6)
  def call
    @chat = current_kid.friend_chats.find(params[:id])
    @message = Message.new

    # The friend says hi out loud. Their hello is recorded the first time anyone calls them (about 1.5 seconds).
    say_hello(@chat.mentor) if current_kid.voice_on
  end

  # "Talk to Bao": open my chat with Bao, or start it the first time
  def create
    # You can only talk to your friends: the village (minus the ones your grown-up turned off)
    # and the characters you made that your grown-up approved
    @mentor = current_kid.friends.find(params[:mentor_id])

    @chat = current_kid.chats.find_by(mentor: @mentor)

    if @chat.nil?
      @chat = Chat.new(title: "Chat with #{@mentor.name}")
      @chat.mentor = @mentor
      @chat.kid = current_kid

      unless @chat.save
        redirect_to mentor_path(@mentor), alert: "Sorry, we couldn't start the chat. Please try again."
        return
      end
    end

    # Little children (4 to 6) may not read yet: they go straight to the call screen
    if current_kid.age_group == "little"
      redirect_to call_chat_path(@chat)
    else
      redirect_to chat_path(@chat)
    end
  end

  # Deletes the chat and all its messages. Only grown-ups can (in the Parent corner),
  # so a parent can always see what was said.
  def destroy
    @chat = current_user.chats.find(params[:id])
    @chat.destroy

    redirect_to parent_path, notice: "Your chat with #{@chat.mentor.name} was deleted.", status: :see_other
  end

  private

  def say_hello(mentor)
    return if mentor.greeting.blank? || mentor.greeting_audio.attached?

    Tempfile.create(["hello", ".mp3"]) do |file|
      Voice.speak(mentor.greeting, mentor: mentor, path: file.path)
      mentor.greeting_audio.attach(io: File.open(file.path), filename: "hello-#{mentor.id}.mp3",
                                   content_type: "audio/mpeg")
    end
  rescue StandardError => e
    Rails.logger.error("Hello audio error: #{e.class} - #{e.message}") # the call still works, just without the hello
  end
end
