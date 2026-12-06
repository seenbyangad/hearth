class MentorsController < ApplicationController
  # Like Dippy: anyone can look at the mentors. You only need an account to chat.
  skip_before_action :authenticate_user!, only: [:index, :show]

  def index
    # Bao gets the big "featured" card at the top of the village, the others go in the grid below
    @featured_mentor = Mentor.village.find_by(name: "Bao")
    @mentors = Mentor.village.where.not(name: "Bao").order(:id)
  end

  def show
    # Other people's characters are private: for them this mentor is "not found"
    @mentor = Mentor.visible_to(current_user).find(params[:id])

    if user_signed_in?
      # My one chat with this mentor (nil if I haven't talked to them yet)
      @chat = current_user.chats.find_by(mentor: @mentor)
      # What this mentor remembers about me, newest first
      @memories = current_user.memories.where(mentor: @mentor).order(created_at: :desc)
    else
      # After signing up or logging in, Devise brings the visitor back to this mentor's page
      store_location_for(:user, mentor_path(@mentor))
    end
  end
end
