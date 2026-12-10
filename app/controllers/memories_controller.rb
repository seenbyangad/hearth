class MemoriesController < ApplicationController
  # "Forget": on a friend's page (by the child) or in the Parent corner (by the parent)
  def destroy
    if parent_mode?
      @memory = current_user.memories.find(params[:id])
      back_to = kid_path(@memory.kid)
    elsif kid_mode?
      @memory = current_kid.memories.find(params[:id])
      back_to = mentor_path(@memory.mentor)
    else
      redirect_to grown_ups_path
      return
    end

    @memory.destroy
    redirect_to back_to, notice: "#{@memory.mentor.name} won't remember that anymore.", status: :see_other
  end
end
