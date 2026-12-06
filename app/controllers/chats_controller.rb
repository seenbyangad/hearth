class ChatsController < ApplicationController
  def index
    # The chat with the newest message comes first (a new message updates the chat's updated_at)
    @chats = current_user.chats.includes(:mentor).order(updated_at: :desc)
  end

  def show
    @chat = current_user.chats.find(params[:id])

    @message = Message.new
  end

  # "Talk to Bao": open my chat with Bao, or start it the first time
  def create
    # You can only talk to village mentors and your own characters
    @mentor = Mentor.visible_to(current_user).find(params[:mentor_id])

    @chat = current_user.chats.find_by(mentor: @mentor)

    if @chat.nil?
      @chat = Chat.new(title: "Chat with #{@mentor.name}")
      @chat.mentor = @mentor
      @chat.user = current_user

      unless @chat.save
        redirect_to mentor_path(@mentor), alert: "Sorry, we couldn't start the chat. Please try again."
        return
      end
    end

    redirect_to chat_path(@chat)
  end

  # Deletes the chat and all its messages, then goes back to the village
  def destroy
    @chat = current_user.chats.find(params[:id])
    @chat.destroy

    redirect_to root_path, notice: "Your chat with #{@chat.mentor.name} was deleted.", status: :see_other
  end
end
