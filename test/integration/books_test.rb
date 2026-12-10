require "test_helper"
require "turbo/broadcastable/test_helper"

# Version 6, "Make a book together"
class BooksTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper

  STORY = {
    title: "The Brave Little Dragon",
    pages: [
      { text: "Leo the dinosaur met a shy dragon.", picture: "A green dinosaur waves at a small purple dragon." },
      { text: "The dragon was scared of the dark.", picture: "The purple dragon hugs a pillow in a dark cave." },
      { text: "A firefly lit the way.", picture: "A glowing firefly floats in front of the dragon." },
      { text: "They had pancakes. The end!", picture: "The friends eat pancakes in a cosy cave." }
    ]
  }.to_json

  def fake_paint
    image = Struct.new(:to_blob).new("RIFF pretend webp")
    ->(*_args, **_options) { image }
  end

  test "📖 Make a book starts writing the book and opens it" do
    sign_in_as_kid kids(:leo)

    assert_enqueued_with(job: BookJob) do
      post chat_books_path(chats(:leo_bao))
    end

    book = kids(:leo).books.last
    assert_redirected_to book_path(book)
    assert_equal mentors(:bao), book.mentor
    follow_redirect!
    assert_select "h1", text: "Bao is writing your book..."
  end

  test "BookJob writes 4 pages from the chat, with the child drawn as their animal, then draws them" do
    book = kids(:leo).books.create!(mentor: mentors(:bao))
    fake_ai = FakeLLMChat.new(STORY)

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      with_fake_method(SafetyCheck, :answer_ok?, ->(_text) { true }) do
        assert_enqueued_jobs 4, only: BookPageJob do
          BookJob.perform_now(book, chats(:leo_bao))
        end
      end
    end

    book.reload
    assert_equal "The Brave Little Dragon", book.title
    assert_equal "drawing", book.status
    assert_equal 4, book.pages.count
    assert_equal "Leo the dinosaur met a shy dragon.", book.pages.first.text

    question = fake_ai.messages.last[:content]
    assert_includes question, "Leo, aged 10, drawn as a little dinosaur"
    assert_includes question, "<chat>"
    assert_includes question, "Leo: I have three deadlines this week." # the chat is in the question
  end

  test "a book that fails the safety check is never shown" do
    book = kids(:leo).books.create!(mentor: mentors(:bao))

    checked = nil
    fake_check = lambda do |text|
      checked = text
      false
    end

    with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new(STORY) }) do
      with_fake_method(SafetyCheck, :answer_ok?, fake_check) do
        BookJob.perform_now(book, chats(:leo_bao))
      end
    end

    assert_equal "failed", book.reload.status
    assert_equal 0, book.pages.count
    # The picture descriptions are checked too: they decide what the pictures show
    JSON.parse(STORY)["pages"].each { |page| assert_includes checked, page["picture"] }
  end

  test "BookPageJob draws the picture, records the page read aloud, and the book is ready after the last page" do
    book = kids(:leo).books.create!(mentor: mentors(:bao), status: "drawing")
    first = book.pages.create!(position: 1, text: "Once upon a time.", picture_description: "A dragon.")
    last = book.pages.create!(position: 2, text: "The end.", picture_description: "A cave.")

    with_fake_method(RubyLLM, :paint, fake_paint) do
      with_fake_method(Voice, :speak, ->(_text, mentor:, path:) { File.binwrite(path, "ID3") && path }) do
        BookPageJob.perform_now(first)
        assert_equal "drawing", book.reload.status

        BookPageJob.perform_now(last)
      end
    end

    assert first.reload.picture.attached?
    assert first.audio.attached?
    assert_equal "ready", book.reload.status
  end

  test "if a picture can't be drawn, the page keeps its words and the book still finishes" do
    book = kids(:leo).books.create!(mentor: mentors(:bao), status: "drawing")
    page = book.pages.create!(position: 1, text: "Once upon a time.", picture_description: "A dragon.")

    with_fake_method(RubyLLM, :paint, ->(*_args, **_options) { raise "refused" }) do
      with_fake_method(Voice, :speak, ->(*_args, **_options) { raise "no internet" }) do
        BookPageJob.perform_now(page)
      end
    end

    assert page.reload.drawing_failed
    assert_equal "ready", book.reload.status
  end

  test "the bookshelf shows my books, and Mia can't open Leo's book" do
    book = kids(:leo).books.create!(mentor: mentors(:bao), title: "The Brave Little Dragon", status: "ready")
    book.pages.create!(position: 1, text: "Once upon a time.")

    sign_in_as_kid kids(:leo)
    get books_path
    assert_select ".bookshelf-title", text: "The Brave Little Dragon"
    get book_path(book)
    assert_select ".book-text", text: "Once upon a time."

    sign_in_as_kid kids(:mia)
    get book_path(book)
    assert_response :not_found
  end

  test "parents can read their children's books" do
    book = kids(:leo).books.create!(mentor: mentors(:bao), title: "The Brave Little Dragon", status: "ready")
    sign_in_as_parent users(:angad)

    get book_path(book)

    assert_response :success
    assert_select ".book-title", text: "The Brave Little Dragon"
  end

  test "at most 5 books a day" do
    sign_in_as_kid kids(:leo)
    5.times { kids(:leo).books.create!(mentor: mentors(:bao)) }

    assert_no_enqueued_jobs(only: BookJob) do
      post chat_books_path(chats(:leo_bao))
    end
    assert_match "5 books today", flash[:alert]
  end

  test "the 5 books a day follow the family's day, not the server's" do
    sign_in_as_kid kids(:leo)
    cookies[:time_zone] = "Pacific/Auckland"

    travel_to Time.utc(2026, 12, 8, 20, 0) do # 20:00 in London is already 9am tomorrow in Auckland
      5.times { kids(:leo).books.create!(mentor: mentors(:bao), created_at: 10.hours.ago) } # 11pm yesterday in Auckland

      assert_enqueued_jobs 1, only: BookJob do
        post chat_books_path(chats(:leo_bao))
      end
    end
  end

  test "🖍️ a ready book becomes a colouring book, drawn as outlines" do
    book = kids(:leo).books.create!(mentor: mentors(:bao), title: "The Brave Little Dragon", status: "ready")
    page = book.pages.create!(position: 1, text: "Once upon a time.", picture_description: "A dragon.")
    sign_in_as_kid kids(:leo)

    assert_enqueued_with(job: ColouringJob) do
      post make_colouring_book_path(book)
    end
    assert_redirected_to colouring_book_path(book)

    prompts = []
    fake_paint = lambda do |prompt, **_options|
      prompts << prompt
      Struct.new(:to_blob).new("RIFF pretend webp")
    end
    with_fake_method(RubyLLM, :paint, fake_paint) { ColouringJob.perform_now(book) }

    assert page.reload.colouring.attached?
    assert_includes prompts.first, "black outlines"
    get colouring_book_path(book)
    assert_select ".colouring-page img"
  end
end
