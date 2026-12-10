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

    # The same chat for every age: type, or tap 🎤 and talk
    redirect_to chat_path(@chat)
  end

  # Deletes the chat and all its messages. Only grown-ups can (in the Parent corner),
  # so a parent can always see what was said.
  def destroy
    @chat = current_user.chats.find(params[:id])
    @chat.destroy

    redirect_to parent_path, notice: "Your chat with #{@chat.mentor.name} was deleted.", status: :see_other
  end

end
