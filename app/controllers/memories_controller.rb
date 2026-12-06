class MemoriesController < ApplicationController
  # "Forget" on a mentor's page: the mentor won't remember this anymore
  def destroy
    @memory = current_user.memories.find(params[:id])
    @memory.destroy

    redirect_to mentor_path(@memory.mentor), notice: "#{@memory.mentor.name} won't remember that anymore.",
                                             status: :see_other
  end
end
