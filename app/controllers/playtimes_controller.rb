# Every minute while a child is playing (and the page is on screen), the page sends "still playing" here
# (see playtime_controller.js). We add the time to today's total, and answer with the minutes left today
# and goodnight: true when they're used up (the page goes to "Goodnight").
class PlaytimesController < ApplicationController
  before_action :require_kid

  def create
    now = Time.current.to_i
    last_beat = session[:last_beat].to_i

    # At most one minute per beat (so sending "still playing" many times doesn't count more)
    seconds = last_beat.zero? ? 60 : [now - last_beat, 60].min
    session[:last_beat] = now

    screen_time = current_kid.screen_times.find_or_create_by(day: family_time.to_date)
    screen_time.update(seconds: screen_time.seconds + seconds)

    render json: {
      minutes_left: current_kid.minutes_left_on(family_time.to_date),
      goodnight: current_kid.time_is_up_on?(family_time.to_date)
    }
  end
end
