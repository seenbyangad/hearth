# One page of a picture book: a few sentences, a picture, and the page read aloud
class BookPage < ApplicationRecord
  belongs_to :book

  has_one_attached :picture
  has_one_attached :audio
  # The same picture as black outlines, to print and colour in (see ColouringJob)
  has_one_attached :colouring

  validates :text, presence: true

  # Shows the page's picture as soon as it's drawn, live
  def broadcast_page
    broadcast_replace_to book, target: "book_page_#{position}", partial: "books/page", locals: { page: self }
  end
end
