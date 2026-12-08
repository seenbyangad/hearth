# Every minute while a child is playing (and the page is on screen), the page sends "still playing" here
# (see playtime_controller.js). We add the time to today's total, and answer:
# - goodnight: true when the daily time is used up or it's bedtime (the page goes to "Goodnight")
# - wiggle_break: true after 20 minutes in a row (the page shows a wiggle break)
class PlaytimesController < ApplicationController
  before_action :require_kid

  BREAK_AFTER = 20.minutes

  def create
    now = Time.current.to_i
    last_beat = session[:last_beat].to_i

    # At most one minute per beat (so sending "still playing" many times doesn't count more)
    seconds = last_beat.zero? ? 60 : [now - last_beat, 60].min
    # A long pause (more than 5 minutes) starts a new "in a row"
    session[:playing_since] = now if last_beat.zero? || now - last_beat > 5.minutes || session[:playing_since].nil?
    session[:last_beat] = now

    screen_time = current_kid.screen_times.find_or_create_by(day: family_time.to_date)
    screen_time.update(seconds: screen_time.seconds + seconds)

    wiggle_break = now - session[:playing_since].to_i >= BREAK_AFTER
    session[:playing_since] = now if wiggle_break # the next break is in 20 minutes

    render json: {
      minutes_left: current_kid.minutes_left_on(family_time.to_date),
      goodnight: current_kid.time_is_up_on?(family_time.to_date) || current_user.bedtime?(family_time),
      wiggle_break: wiggle_break
    }
  end
end
