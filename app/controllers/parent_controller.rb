# The Parent corner: everything a grown-up needs, behind the PIN
class ParentController < ApplicationController
  before_action :require_parent_mode

  def show
    @kids = current_user.kids.order(:created_at)
    @today = family_time.to_date
  end

  # Family settings: bedtime (both empty = no bedtime)
  def update
    if current_user.update(params.require(:user).permit(:bedtime_from, :bedtime_to))
      redirect_to parent_path, notice: "Bedtime is saved.", status: :see_other
    else
      redirect_to parent_path, alert: "Bedtime must look like 19:30.", status: :see_other
    end
  end
end
