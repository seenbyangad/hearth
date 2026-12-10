class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Every page needs a logged-in user (unless a controller skips this)
  before_action :authenticate_user!

  # Let Devise save first_name when signing up or editing the account
  before_action :configure_permitted_parameters, if: :devise_controller?

  # Children can't open "My account" (the parent's email and password)
  before_action :keep_kids_out_of_account_settings, if: :devise_controller?

  # When the daily time is used up, or it's bedtime, children go to the "Goodnight" page
  before_action :send_to_goodnight_when_time_is_up

  # Lets the views use current_kid, kid_mode?, parent_mode? and family_time too
  helper_method :current_kid, :kid_mode?, :parent_mode?, :family_time

  # Version 6, Hearth for Kids. A family shares one account, and the app is always in one of two modes:
  # - kid mode: a child tapped their face on "Who's playing?". They see the village and their own chats.
  # - parent mode: the parent logged in or typed their password on the "Grown-ups" page. They see "Who's playing?" and the Parent corner.
  # The mode is saved in the session (a cookie that only our server can read).

  # The child who is playing right now (nil in parent mode)
  def current_kid
    return nil unless user_signed_in? && session[:kid_id]

    @current_kid ||= current_user.kids.find_by(id: session[:kid_id])
  end

  def kid_mode?
    current_kid.present?
  end

  def parent_mode?
    user_signed_in? && !kid_mode? && session[:parent_mode] == true
  end

  # The time where the family lives. The browser tells us its time zone in a cookie (see application.js),
  # so bedtime and "today" are right for them, not for our server.
  def family_time
    zone = ActiveSupport::TimeZone[cookies[:time_zone].to_s] || Time.zone
    Time.current.in_time_zone(zone)
  end

  private

  def send_to_goodnight_when_time_is_up
    return unless kid_mode?
    return if devise_controller? || ["grown_ups", "goodnight", "playtimes"].include?(controller_name)

    if current_kid.time_is_up_on?(family_time.to_date) || current_user.bedtime?(family_time)
      redirect_to goodnight_path, status: :see_other
    end
  end

  # Kid mode starts when a child taps their face (see KidsController#play)
  def start_kid_mode(kid)
    session[:parent_mode] = nil
    session[:kid_id] = kid.id
  end

  # Parent mode starts after logging in, or typing the password on the "Grown-ups" page
  def start_parent_mode
    session[:kid_id] = nil
    session[:parent_mode] = true
  end

  # For the pages children use (the village, chats...): a child must be playing
  def require_kid
    return if kid_mode?

    if parent_mode?
      redirect_to play_path # the grown-up hands the tablet over on "Who's playing?"
    else
      redirect_to grown_ups_path
    end
  end

  # For the Parent corner: you need to be in parent mode (log in, or type the password)
  def require_parent_mode
    return if parent_mode?

    redirect_to grown_ups_path, alert: "Grown-ups only! Type your password to come in."
  end

  # Where to go after logging in or signing up. (Parent mode is started by the log in itself,
  # see app/controllers/users: never here, because Devise also comes here for someone already logged in.)
  def after_sign_in_path_for(user)
    if user.kids.any?
      play_path
    else
      parent_path # no children yet: add one in the Parent corner
    end
  end

  def keep_kids_out_of_account_settings
    redirect_to root_path if kid_mode? && controller_name == "registrations"
  end

  def configure_permitted_parameters
    # kids_attributes: the first child, on the sign up form (only the first time: name and age)
    devise_parameter_sanitizer.permit(:sign_up, keys: [:first_name, { kids_attributes: [:name, :age] }])
    devise_parameter_sanitizer.permit(:account_update, keys: [:first_name])
  end
end
