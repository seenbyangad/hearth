# Logging in (Devise does the work). Knowing the password means you're the parent,
# so a real log in starts parent mode. (Only here: Devise also uses "after sign in" to send away
# someone who is already logged in, and a child in kid mode must never get parent mode that way.)
class Users::SessionsController < Devise::SessionsController
  def create
    super { start_parent_mode }
  end
end
