# Shown to the parent in the Parent corner when Hearth's safety net steps in (version 6).
# - "serious": the child may be in danger (they got the pre-written "tell a grown-up" answer)
# - "watch": not dangerous, but worth a hug (sad, left out, worried...)
class SafetyAlert < ApplicationRecord
  belongs_to :kid
  belongs_to :chat
  belongs_to :message, optional: true

  validates :level, inclusion: { in: ["watch", "serious"] }
  validates :source, inclusion: { in: ["child", "friend"] }

  scope :unseen, -> { where(seen_at: nil) }

  def serious?
    level == "serious"
  end
end
