# Draws one page's picture and records the page read aloud (version 6, "Make a book together").
# The 4 pages of a book are done at the same time, so the book is ready in about a minute.
class BookPageJob < ApplicationJob
  queue_as :default

  def perform(page)
    book = page.book

    read_aloud(page, book.mentor)
    draw(page)

    page.broadcast_page
    book.finish_if_all_drawn
  end

  private

  # The page in the friend's voice (about 1.5 seconds). If it fails, the page just has no 🔊.
  def read_aloud(page, mentor)
    Tempfile.create(["page", ".mp3"]) do |file|
      Voice.speak(page.text, mentor: mentor, path: file.path)
      page.audio.attach(io: File.open(file.path), filename: "page-#{page.id}.mp3", content_type: "audio/mpeg")
    end
  rescue StandardError => e
    Rails.logger.error("Book page audio error: #{e.class} - #{e.message}")
  end

  # The picture, in the same soft style as the village (about a minute, about $0.006)
  def draw(page)
    prompt = "An illustration for a page of a cosy children's picture book: #{page.picture_description} " \
             "Soft, warm, flat illustration, pastel colours, gentle rounded shapes, friendly happy faces, " \
             "cosy light, full scene. No text, no letters, no words anywhere."
    image = RubyLLM.paint(prompt, model: "gpt-image-2", size: "1024x1024",
                                  provider_options: { quality: "low", output_format: "webp", output_compression: 80 })

    page.picture.attach(io: StringIO.new(image.to_blob), filename: "page-#{page.id}.webp", content_type: "image/webp")
  rescue StandardError => e
    Rails.logger.error("Book page drawing error: #{e.class} - #{e.message}")
    page.update(drawing_failed: true)
  end
end
