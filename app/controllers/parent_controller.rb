# The Parent corner: everything a grown-up needs, behind the PIN
class ParentController < ApplicationController
  before_action :require_parent_mode

  def show
    @kids = current_user.kids.order(:created_at)
  end
end
