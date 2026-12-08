# Picture books (version 6, "Make a book together"): the bookshelf, one book, and "📖 Make a book" in a chat
class BooksController < ApplicationController
  before_action :require_kid, except: [:show]

  # Each book costs about 3 cents (4 pictures and the words read aloud), so at most 5 a day per child
  MAX_PER_DAY = 5

  # The bookshelf
  def index
    @books = current_kid.books.where.not(status: "failed").order(created_at: :desc)
  end

  # Reading a book (children read their own books, and parents can read their children's books too)
  def show
    if parent_mode?
      @book = Book.where(kid: current_user.kids).find(params[:id])
    elsif kid_mode?
      @book = current_kid.books.find(params[:id])
    else
      redirect_to new_pin_path
    end
  end

  # "📖 Make a book" in a chat
  def create
    chat = current_kid.chats.find(params[:chat_id])

    if current_kid.books.where(created_at: Time.current.all_day).count >= MAX_PER_DAY
      redirect_to chat_path(chat), alert: "That's 5 books today! Let's make more tomorrow.", status: :see_other
      return
    end

    book = current_kid.books.create!(mentor: chat.mentor)
    BookJob.perform_later(book, chat)
    redirect_to book_path(book), status: :see_other
  end
end
