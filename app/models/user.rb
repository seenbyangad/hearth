class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :chats, dependent: :destroy
  has_many :memories, dependent: :destroy
  # The characters (mentors) this user made
  has_many :characters, class_name: "Mentor", dependent: :destroy

  validates :first_name, presence: true
end
