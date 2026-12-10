# "Grown-ups only": to leave kid mode and open the Parent corner, the parent types their account password.
# (One secret for the whole family account: there's no separate PIN to choose and remember.)
class GrownUpsController < ApplicationController
  # After 5 wrong passwords, wait 5 minutes (so a child can't just keep guessing)
  MAX_TRIES = 5

  def new
  end

  def create
    if locked?
      redirect_to grown_ups_path, alert: "Too many tries. Ask your grown-up, or wait 5 minutes.", status: :see_other
    elsif current_user.valid_password?(params[:password].to_s)
      session[:password_tries] = 0
      start_parent_mode
      redirect_to parent_path, status: :see_other
    else
      session[:password_tries] = session[:password_tries].to_i + 1
      session[:locked_at] = Time.current.to_i if session[:password_tries] >= MAX_TRIES
      redirect_to grown_ups_path, alert: "That's not the right password.", status: :see_other
    end
  end

  private

  def locked?
    locked_at = session[:locked_at].to_i
    return false if locked_at.zero?

    if Time.current.to_i - locked_at < 5.minutes
      true
    else
      session[:password_tries] = 0
      session[:locked_at] = nil
      false
    end
  end
end
