# Picture books (version 6, "Make a book together"): the bookshelf, one book, and "📖 Make a book" in a chat
class BooksController < ApplicationController
  before_action :require_kid, except: [:show, :colouring]

  # Each book costs about 3 cents (4 pictures and the words read aloud), so at most 5 a day per child
  MAX_PER_DAY = 5

  # The bookshelf
  def index
    @books = current_kid.books.where.not(status: "failed").order(created_at: :desc)
  end

  # Reading a book (children read their own books, and parents can read their children's books too)
  def show
    find_book_for_kid_or_parent
  end

  # 🖍️ "Make a colouring book": the 4 pictures again, as black outlines to print (about 2 cents)
  def make_colouring
    book = current_kid.books.find(params[:id])
    ColouringJob.perform_later(book) if book.ready? && book.pages.none? { |page| page.colouring.attached? }

    redirect_to colouring_book_path(book), status: :see_other
  end

  # The colouring pages, ready to print (for the child, or the parent who prints them)
  def colouring
    find_book_for_kid_or_parent
  end

  # "📖 Make a book" in a chat
  def create
    chat = current_kid.friend_chats.find(params[:chat_id])

    # (the family's day, not the server's)
    if current_kid.books.where(created_at: family_time.all_day).count >= MAX_PER_DAY
      redirect_to chat_path(chat), alert: "That's 5 books today! Let's make more tomorrow.", status: :see_other
      return
    end

    book = current_kid.books.create!(mentor: chat.mentor)
    BookJob.perform_later(book, chat)
    redirect_to book_path(book), status: :see_other
  end

  private

  def find_book_for_kid_or_parent
    if parent_mode?
      @book = Book.where(kid: current_user.kids).find(params[:id])
    elsif kid_mode?
      @book = current_kid.books.find(params[:id])
    else
      redirect_to grown_ups_path
    end
  end
end
