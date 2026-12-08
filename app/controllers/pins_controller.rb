# The parent's 4-digit PIN.
# - new / create: "Grown-ups only": type the PIN to leave kid mode and open the Parent corner
# - edit / update: choose or change the PIN (in parent mode)
class PinsController < ApplicationController
  before_action :require_parent_mode, only: [:edit, :update]

  # After 5 wrong PINs, wait 5 minutes (so a child can't just try every number)
  MAX_TRIES = 5

  def new
    # No PIN yet: the parent chooses one first (they need parent mode for that, so they log in again)
    redirect_to edit_pin_path unless current_user.pin_set? || !parent_mode?
  end

  def create
    if pin_locked?
      redirect_to new_pin_path, alert: "Too many tries. Ask your grown-up, or wait 5 minutes.", status: :see_other
    elsif current_user.authenticate_pin(params[:pin].to_s)
      session[:pin_tries] = 0
      start_parent_mode
      redirect_to parent_path, status: :see_other
    else
      session[:pin_tries] = session[:pin_tries].to_i + 1
      session[:pin_locked_at] = Time.current.to_i if session[:pin_tries] >= MAX_TRIES
      redirect_to new_pin_path, alert: "That's not the right PIN.", status: :see_other
    end
  end

  def edit
  end

  def update
    current_user.pin = params[:pin].to_s

    if current_user.save
      redirect_to parent_path, notice: "Your PIN is saved. You'll need it to leave kid mode.", status: :see_other
    else
      flash.now[:alert] = "Your PIN must be 4 numbers."
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def pin_locked?
    locked_at = session[:pin_locked_at].to_i
    return false if locked_at.zero?

    if Time.current.to_i - locked_at < 5.minutes
      true
    else
      session[:pin_tries] = 0
      session[:pin_locked_at] = nil
      false
    end
  end
end
