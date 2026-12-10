# Signing up (Devise does the work). One page: the grown-up's account and their first child.
# Then the child can start playing right away (kid mode); the password opens the Parent corner later.
class Users::RegistrationsController < Devise::RegistrationsController
  def create
    super { |user| start_kid_mode(user.kids.first) if user.persisted? }
  end

  protected

  # Devise builds the new user for the form. We add one empty child, so the form shows the child's fields
  # (and signing up without a child doesn't work: the child needs a name and an age).
  def build_resource(hash = {})
    super
    resource.kids.build if resource.kids.empty?
  end

  # After signing up: straight to the child's village
  def after_sign_up_path_for(_user)
    root_path
  end
end
