class MentorsController < ApplicationController
  # Like Dippy: anyone can look at the mentors. You only need an account to chat.
  skip_before_action :authenticate_user!, only: [:index, :show]
  # Logged in, the village is for the child who is playing (a grown-up goes to "Who's playing?" first)
  before_action :require_kid, except: [:index, :show, :approve, :destroy]
  before_action :require_kid_when_logged_in, only: [:index, :show]
  # Approving a child's character is for grown-ups
  before_action :require_parent_mode, only: [:approve]

  def index
    # Bao gets the big "featured" card at the top of the village, the others go in the grid below
    @featured_mentor = Mentor.village.find_by(name: "Bao")
    @mentors = Mentor.village.where.not(name: "Bao").order(:id)

    # In kid mode: the friends the parent turned off are hidden
    @featured_mentor = nil if kid_mode? && current_kid.hidden_mentor_ids.include?(@featured_mentor&.id)
    @mentors = @mentors.where.not(id: current_kid.hidden_mentor_ids) if kid_mode?

    # Logged in: the characters this child made, oldest first
    @characters = kid_mode? ? current_kid.characters.order(:created_at) : []
  end

  def show
    # Other people's characters are private: for them this mentor is "not found"
    @mentor = Mentor.visible_to(current_kid).find(params[:id])
    # A village friend the parent turned off is "not found" for this child
    raise ActiveRecord::RecordNotFound if kid_mode? && current_kid.hidden_mentor_ids.include?(@mentor.id)

    return unless kid_mode?

    # My one chat with this mentor (nil if I haven't talked to them yet)
    @chat = current_kid.chats.find_by(mentor: @mentor)
    # What this mentor remembers about me, newest first
    @memories = current_kid.memories.where(mentor: @mentor).order(created_at: :desc)
  end

  # "Create a character"
  def new
    # Already 10 characters: no point filling in the form (the model would refuse to save it anyway)
    if current_kid.characters.count >= Mentor::MAX_CHARACTERS
      redirect_to root_path, alert: "You can have up to #{Mentor::MAX_CHARACTERS} characters. " \
                                    "Delete one to make room for a new one."
      return
    end

    @mentor = Mentor.new
  end

  def create
    @mentor = Mentor.new(character_params)
    @mentor.user = current_user # the family
    @mentor.kid = current_kid   # the child who made it: it waits for their grown-up's ✅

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

    if current_kid.characters.count >= Mentor::MAX_CHARACTERS
      @write_error = "You can have up to #{Mentor::MAX_CHARACTERS} characters. Delete one to make room for a new one."
    elsif @idea.blank?
      @write_error = "Write one line about your character first."
    else
      fields = CharacterWriter.write(@idea, name: @mentor.name)
      # Everything ✨ wrote is shown to the child (and the hello is read aloud), so it goes through the answer check
      fields = nil if fields && !SafetyCheck.answer_ok?(fields.values_at("name", "tagline", "personality",
                                                                          "greeting", "appearance").join("\n"))

      if fields
        @mentor.assign_attributes(fields.slice("name", "specialty", "tagline", "personality",
                                               "appearance", "greeting", "starters", "voice", "voice_style"))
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
    @mentor = current_kid.characters.find(params[:id])
  end

  def update
    @mentor = current_kid.characters.find(params[:id])

    if @mentor.update(character_params)
      # What changed (read it now: the next save would forget it)
      new_look = @mentor.saved_change_to_appearance?
      new_hello = @mentor.saved_change_to_greeting? || @mentor.saved_change_to_voice?
      changed = @mentor.saved_changes.except("updated_at", "system_prompt").any?

      # A changed friend needs the grown-up's ✅ again (so the parent always approved what the friend is now)
      @mentor.update(approved_at: nil) if changed && @mentor.approved?
      # A new hello needs to be recorded again (see ChatsController#call)
      @mentor.greeting_audio.purge if new_hello && @mentor.greeting_audio.attached?
      # A new look needs a new picture
      @mentor.draw_picture if new_look
      redirect_to mentor_path(@mentor), notice: "#{@mentor.name} is updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # "Delete": also deletes my chat with this character and everything they remember (dependent: :destroy)
  # (the child who made it, or a grown-up in the Parent corner)
  def destroy
    if parent_mode?
      @mentor = current_user.characters.find(params[:id])
    elsif kid_mode?
      @mentor = current_kid.characters.find(params[:id])
    else
      redirect_to grown_ups_path
      return
    end
    @mentor.destroy

    redirect_to (parent_mode? ? parent_path : root_path), notice: "#{@mentor.name} has left the village.",
                                                          status: :see_other
  end

  # "Draw again": a new picture for one of my characters
  def redraw
    @mentor = current_kid.characters.find(params[:id])

    if @mentor.drawing?
      redirect_to mentor_path(@mentor), notice: "Hearth is already drawing #{@mentor.name}.", status: :see_other
    else
      @mentor.draw_picture
      redirect_to mentor_path(@mentor), status: :see_other
    end
  end

  # ✅ in the Parent corner: the child can now talk to the character they made
  def approve
    @mentor = current_user.characters.find(params[:id])
    @mentor.update(approved_at: Time.current)

    redirect_to parent_path, notice: "#{@mentor.name} can now play with #{@mentor.kid&.name}!", status: :see_other
  end

  private

  def require_kid_when_logged_in
    require_kid if user_signed_in?
  end

  # The fields a user can fill in. The AI instructions (system_prompt) are written by the Mentor model.
  def character_params
    # starters: [] means "a list of texts" (the 3 conversation starter boxes)
    params.require(:mentor).permit(:name, :specialty, :tagline, :personality, :appearance, :greeting,
                                   :voice, :voice_style, starters: [])
  end
end
