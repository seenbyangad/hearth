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

  # The sign up form also adds the first child (their name and age), see app/controllers/users
  accepts_nested_attributes_for :kids

  validates :first_name, presence: true
end
