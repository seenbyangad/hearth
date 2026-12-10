# A 4-page picture book a child makes with a friend (version 6, "Make a book together").
# BookJob writes it, then BookPageJob draws each picture and records each page read aloud.
# See docs/specs/v6-hearth-for-kids.md, part 5.
class Book < ApplicationRecord
  belongs_to :kid
  belongs_to :mentor
  has_many :pages, -> { order(:position) }, class_name: "BookPage", dependent: :destroy

  validates :status, inclusion: { in: ["writing", "drawing", "ready", "failed"] }

  # The first page's picture is the cover
  def cover
    pages.first&.picture
  end

  def ready?
    status == "ready"
  end

  # When every page has its picture, the book is ready
  def finish_if_all_drawn
    return unless pages.reload.any? && pages.all? { |page| page.picture.attached? || page.drawing_failed }

    update(status: "ready")
    broadcast_replace_to self, target: "book_status", partial: "books/status", locals: { book: self }
  end
end
