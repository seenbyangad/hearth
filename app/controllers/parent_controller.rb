# The Parent corner: everything a grown-up needs, behind the PIN
class ParentController < ApplicationController
  before_action :require_parent_mode

  def show
    @kids = current_user.kids.order(:created_at)
    @today = family_time.to_date

    # Needs your attention: alerts you haven't seen yet, the most serious first
    @alerts = SafetyAlert.where(kid: @kids).unseen.includes(:kid, :message, chat: :mentor)
                         .order(Arel.sql("CASE level WHEN 'serious' THEN 0 ELSE 1 END"), created_at: :desc)

    # Friends your children made, waiting for your ✅
    @waiting_characters = current_user.characters.where(approved_at: nil).includes(:kid).order(:created_at)

    # "What they talked about" today: written in the background if there's something new
    @summaries = DailySummary.where(kid: @kids, day: @today).index_by(&:kid_id)
    # (with the family's time zone, so "today" means the same day for the job as for the parent)
    @kids.each { |kid| DailySummaryJob.perform_later(kid, @today, family_time.time_zone.name) }

    @books = Book.where(kid: @kids, status: "ready").includes(:kid, :mentor).order(created_at: :desc).limit(8)
  end

  # Family settings: bedtime (both empty = no bedtime)
  def update
    if current_user.update(params.require(:user).permit(:bedtime_from, :bedtime_to))
      redirect_to parent_path, notice: "Bedtime is saved.", status: :see_other
    else
      redirect_to parent_path, alert: "Bedtime must look like 19:30.", status: :see_other
    end
  end

  # Reading one of your children's chats (read only)
  def chat
    @chat = current_user.chats.find(params[:id])
    @alerts_by_message = @chat.safety_alerts.index_by(&:message_id)
  end
end
