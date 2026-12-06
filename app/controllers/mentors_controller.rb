class MentorsController < ApplicationController
  # Like Dippy: anyone can look at the mentors. You only need an account to chat.
  skip_before_action :authenticate_user!, only: [:index, :show]

  def index
    # Bao gets the big "featured" card at the top of the village, the others go in the grid below
    @featured_mentor = Mentor.find_by(name: "Bao")
    @mentors = Mentor.where.not(name: "Bao").order(:id)
  end

  def show
    @mentor = Mentor.find(params[:id])

    if user_signed_in?
      @chats = current_user.chats.where(mentor: @mentor).order(created_at: :desc)
    else
      @chats = []
      # After signing up or logging in, Devise brings the visitor back to this mentor's page
      store_location_for(:user, mentor_path(@mentor))
    end
  end
end
