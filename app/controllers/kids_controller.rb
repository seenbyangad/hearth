# The children of the family: "Who's playing?" (index), adding and changing children in the Parent corner,
# and "play" (a child taps their face and kid mode starts).
class KidsController < ApplicationController
  before_action :require_parent_mode
  before_action :set_kid, only: [:show, :edit, :update, :destroy, :play]

  # "Who's playing?": one big face per child
  def index
    # First time: choose a PIN and add a child before anyone can play
    redirect_to parent_path unless current_user.pin_set? && current_user.kids.any?

    @kids = current_user.kids.order(:created_at)
  end

  # One child in the Parent corner: their days, chats, memories and books
  def show
    @today = family_time.to_date
    @summaries = @kid.daily_summaries.where.not(text: nil).order(day: :desc).limit(7)
    @chats = @kid.chats.includes(:mentor).order(updated_at: :desc)
    @alerts = @kid.safety_alerts.includes(:message, chat: :mentor).order(created_at: :desc).limit(20)
    @memories = @kid.memories.includes(:mentor).order(created_at: :desc)
    @books = @kid.books.where(status: "ready").includes(:mentor).order(created_at: :desc)
    @week_minutes = @kid.screen_times.where(day: (@today - 6)..@today).sum(:seconds) / 60
  end

  def new
    @kid = Kid.new(avatar: Kid::AVATARS.sample)
  end

  def create
    @kid = current_user.kids.new(kid_params)

    if @kid.save
      redirect_to parent_path, notice: "#{@kid.avatar} #{@kid.name} has joined the family!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @kid.update(kid_params)
      redirect_to parent_path, notice: "#{@kid.name}'s settings are saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # Also deletes their chats, memories and characters (dependent: :destroy in app/models/kid.rb)
  def destroy
    @kid.destroy
    redirect_to parent_path, notice: "#{@kid.name} was removed, with their chats and memories.", status: :see_other
  end

  # A child tapped their face: kid mode starts, and only the PIN can end it
  def play
    unless current_user.pin_set?
      redirect_to edit_pin_path, alert: "Choose a PIN first, so only you can leave kid mode."
      return
    end

    start_kid_mode(@kid)
    redirect_to root_path, status: :see_other
  end

  private

  def set_kid
    @kid = current_user.kids.find(params[:id])
  end

  def kid_params
    # allowed_friend_ids: [] means "a list of ids" (the village friends with a tick, see app/models/kid.rb)
    params.require(:kid).permit(:name, :age, :avatar, :daily_minutes, :voice_on, :live_calls_on,
                                allowed_friend_ids: [])
  end
end
