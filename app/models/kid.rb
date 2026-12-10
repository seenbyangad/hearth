# A child in the family (version 6, Hearth for Kids). The parent is the user who signed up.
# We only keep what Hearth needs: a first name or nickname, an age and an animal to tap. No email, no photo.
class Kid < ApplicationRecord
  belongs_to :user # the parent
  # (alerts first: they point to chats and messages, so they must be deleted before them)
  has_many :safety_alerts, dependent: :destroy
  has_many :chats, dependent: :destroy
  has_many :screen_times, dependent: :destroy
  has_many :books, dependent: :destroy
  has_many :daily_summaries, dependent: :destroy
  has_many :memories, dependent: :destroy
  # The friends this child made with ✨ (they wait for the parent's ✅ before the child can talk to them)
  has_many :characters, class_name: "Mentor", dependent: :destroy

  # The animals a child can pick as their face on the "Who's playing?" screen.
  # In picture books, the child is drawn as their animal (never as a real child).
  ANIMALS = { "🦊" => "fox", "🐼" => "panda", "🐸" => "frog", "🦁" => "lion", "🐰" => "bunny", "🐢" => "turtle",
              "🦄" => "unicorn", "🐙" => "octopus", "🐝" => "bee", "🦉" => "owl", "🐳" => "whale",
              "🦖" => "dinosaur" }.freeze
  AVATARS = ANIMALS.keys.freeze
  AGES = (4..12)
  # A new child gets a random animal (the parent can change it in their settings)
  attribute :avatar, default: -> { AVATARS.sample }

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 20 }, uniqueness: { scope: :user_id, case_sensitive: false }
  validates :age, inclusion: { in: AGES, message: "must be between 4 and 12" }
  validates :avatar, inclusion: { in: AVATARS }
  validates :daily_minutes, numericality: { only_integer: true, in: 5..180 }

  # How many minutes they used Hearth on a day (today in the family's time zone, see ApplicationController)
  def minutes_on(day)
    (screen_times.find_by(day: day)&.seconds.to_i / 60.0).round
  end

  def minutes_left_on(day)
    [daily_minutes - minutes_on(day), 0].max
  end

  def time_is_up_on?(day)
    minutes_left_on(day).zero?
  end

  # The chats this child can use: only with friends they're still allowed to talk to
  # (if the parent turns a friend off, their old chat closes too; the parent can still read it)
  def friend_chats
    chats.where(mentor: friends)
  end

  # The parent's form has a tick box for each village friend the child CAN talk to.
  # We save the opposite: the ones without a tick (so new village friends are on by default).
  def allowed_friend_ids
    Mentor.village.where.not(id: hidden_mentor_ids).ids
  end

  def allowed_friend_ids=(ids)
    allowed = Array(ids).reject(&:blank?).map(&:to_i)
    self.hidden_mentor_ids = Mentor.village.ids - allowed
  end

  # "fox" for 🦊 (how they're drawn in their picture books)
  def animal
    ANIMALS[avatar]
  end

  # Live calls (the bonus in part 4 of the spec): only for 10 to 12 year olds, and only if the parent turned them on.
  # In a live call the friend's voice can't be checked before the child hears it, so it's for older children.
  def live_calls?
    live_calls_on && age >= 10
  end

  # Friends talk differently to a 5-year-old and an 11-year-old (see app/models/kid_rules.rb)
  # "little" = 4 to 6, "middle" = 7 to 9, "big" = 10 to 12
  def age_group
    if age <= 6
      "little"
    elsif age <= 9
      "middle"
    else
      "big"
    end
  end

  # The friends this child can talk to: the village (minus the ones the parent turned off),
  # plus the characters they made that the parent approved
  def friends
    village = Mentor.village.where.not(id: hidden_mentor_ids)
    village.or(Mentor.where(kid: self).where.not(approved_at: nil))
  end
end
