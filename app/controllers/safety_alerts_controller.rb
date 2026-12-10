# "Seen" on an alert in the Parent corner (version 6)
class SafetyAlertsController < ApplicationController
  before_action :require_parent_mode

  def update
    alert = SafetyAlert.where(kid: current_user.kids).find(params[:id])
    alert.update(seen_at: Time.current)

    redirect_to params[:back] == "kid" ? kid_path(alert.kid) : parent_path, status: :see_other
  end
end
