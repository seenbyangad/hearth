# How many seconds a child used Hearth on one day (version 6, see PlaytimeController)
class ScreenTime < ApplicationRecord
  belongs_to :kid

  validates :day, presence: true, uniqueness: { scope: :kid_id }
end
