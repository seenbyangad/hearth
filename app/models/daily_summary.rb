# "What they talked about": one short summary per child per day, for the Parent corner (version 6).
# Written by DailySummaryJob, and written again when there are new messages.
class DailySummary < ApplicationRecord
  belongs_to :kid

  validates :day, presence: true, uniqueness: { scope: :kid_id }
end
