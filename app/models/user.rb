class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Version 6: the user is the parent. Each child has their own chats, memories and characters.
  has_many :kids, dependent: :destroy
  has_many :chats, through: :kids
  has_many :memories, through: :kids
  # The characters made in this family (each one also belongs to the child who made it)
  has_many :characters, class_name: "Mentor", dependent: :destroy

  # The parent's 4-digit PIN, needed to leave kid mode or open the Parent corner.
  # has_secure_password scrambles it like a password (in the pin_digest column):
  # user.pin = "1234" saves it, and user.authenticate_pin("1234") checks it.
  has_secure_password :pin, validations: false

  validates :first_name, presence: true
  validates :pin, format: { with: /\A\d{4}\z/, message: "must be 4 numbers" }, allow_nil: true
  # Bedtime, like "19:30" to "07:00" (both empty = no bedtime)
  validates :bedtime_from, :bedtime_to, format: { with: /\A([01]\d|2[0-3]):[0-5]\d\z/ }, allow_blank: true

  # true when the parent has chosen a PIN
  def pin_set?
    pin_digest.present?
  end
end
