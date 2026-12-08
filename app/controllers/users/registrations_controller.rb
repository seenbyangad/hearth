# Signing up (Devise does the work). The person who signs up is the parent, so parent mode starts.
class Users::RegistrationsController < Devise::RegistrationsController
  def create
    super { |user| start_parent_mode if user.persisted? }
  end
end
