# "Time's up for today!" (or it's bedtime). Friends wave goodbye, and suggest something to do away from the screen.
class GoodnightController < ApplicationController
  before_action :require_kid

  # Things to do away from the screen (one is picked each time)
  IDEAS = [
    "Draw a picture of your favourite Hearth friend.",
    "Tell someone in your family about your day.",
    "Build the tallest tower you can.",
    "Go outside and find three different leaves.",
    "Make up a dance with someone you love.",
    "Read a book with a grown-up.",
    "Help get dinner ready (ask a grown-up first!)."
  ].freeze

  def show
    @bedtime = current_user.bedtime?(family_time)
    @idea = IDEAS.sample
    @friends = current_kid.friends.limit(5)
  end
end
