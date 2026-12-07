class MentorsController < ApplicationController
  # Like Dippy: anyone can look at the mentors. You only need an account to chat.
  skip_before_action :authenticate_user!, only: [:index, :show]

  def index
    # Bao gets the big "featured" card at the top of the village, the others go in the grid below
    @featured_mentor = Mentor.village.find_by(name: "Bao")
    @mentors = Mentor.village.where.not(name: "Bao").order(:id)

    # Logged in: the characters I made, oldest first
    @characters = user_signed_in? ? current_user.characters.order(:created_at) : []

    # A visitor's "Talk to Bao" button goes to sign up. Afterwards, Devise brings them to Bao's page.
    store_location_for(:user, mentor_path(@featured_mentor)) if !user_signed_in? && @featured_mentor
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

  # "Create a character"
  def new
    # Already 10 characters: no point filling in the form (the model would refuse to save it anyway)
    if current_user.characters.count >= Mentor::MAX_CHARACTERS
      redirect_to root_path, alert: "You can have up to #{Mentor::MAX_CHARACTERS} characters. " \
                                    "Delete one to make room for a new one."
      return
    end

    @mentor = Mentor.new
  end

  def create
    @mentor = Mentor.new(character_params)
    @mentor.user = current_user

    if @mentor.save
      @mentor.draw_picture # in the background: the picture appears on their page in about a minute
      redirect_to mentor_path(@mentor), notice: "Welcome to the village, #{@mentor.name}!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  # "✨ Write the rest": the AI writes every field from one line (see app/models/character_writer.rb).
  # Nothing is saved: we send back the same form, filled in, and the user can change anything before Create.
  def write
    @mentor = Mentor.new(character_params) # keeps what was already typed, like a name
    @idea = params[:idea].to_s.strip.first(200)

    if current_user.characters.count >= Mentor::MAX_CHARACTERS
      @write_error = "You can have up to #{Mentor::MAX_CHARACTERS} characters. Delete one to make room for a new one."
    elsif @idea.blank?
      @write_error = "Write one line about your character first."
    else
      fields = CharacterWriter.write(@idea, name: @mentor.name)

      if fields
        @mentor.assign_attributes(fields.slice("name", "specialty", "tagline", "personality",
                                               "appearance", "greeting", "starters"))
      else
        @write_error = "Hearth couldn't write the character right now. Try again, or fill it in yourself."
      end
    end

    # Swap the form on the page for the filled-in one (Turbo Stream, no page reload)
    render turbo_stream: turbo_stream.replace("character_form", partial: "mentors/form",
                                                                locals: { mentor: @mentor, idea: @idea,
                                                                          write_error: @write_error })
  end

  # "Edit": only for my own characters
  def edit
    @mentor = current_user.characters.find(params[:id])
  end

  def update
    @mentor = current_user.characters.find(params[:id])

    if @mentor.update(character_params)
      # A new look needs a new picture
      @mentor.draw_picture if @mentor.saved_change_to_appearance?
      redirect_to mentor_path(@mentor), notice: "#{@mentor.name} is updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # "Delete": also deletes my chat with this character and everything they remember (dependent: :destroy)
  def destroy
    @mentor = current_user.characters.find(params[:id])
    @mentor.destroy

    redirect_to root_path, notice: "#{@mentor.name} has left the village.", status: :see_other
  end

  # "Draw again": a new picture for one of my characters
  def redraw
    @mentor = current_user.characters.find(params[:id])

    if @mentor.drawing?
      redirect_to mentor_path(@mentor), notice: "Hearth is already drawing #{@mentor.name}.", status: :see_other
    else
      @mentor.draw_picture
      redirect_to mentor_path(@mentor), status: :see_other
    end
  end

  private

  # The fields a user can fill in. The AI instructions (system_prompt) are written by the Mentor model.
  def character_params
    # starters: [] means "a list of texts" (the 3 conversation starter boxes)
    params.require(:mentor).permit(:name, :specialty, :tagline, :personality, :appearance, :greeting, starters: [])
  end
end
