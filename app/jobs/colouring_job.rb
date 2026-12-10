# 🖍️ Turns a picture book into a colouring book: each page's picture drawn again as black outlines,
# to print and colour in with real crayons (away from the screen!). Bonus from part 5 of the spec.
class ColouringJob < ApplicationJob
  queue_as :default

  def perform(book)
    book.pages.each do |page|
      next if page.colouring.attached?

      prompt = "A black-and-white colouring page for young children: #{page.picture_description} " \
               "Thick, clean black outlines on pure white paper. No colour, no grey, no shading. " \
               "Simple shapes with big spaces to colour in. No text, no letters, no words."
      image = RubyLLM.paint(prompt, model: "gpt-image-2", size: "1024x1024",
                                    provider_options: { quality: "low", output_format: "webp", output_compression: 80 })
      page.colouring.attach(io: StringIO.new(image.to_blob), filename: "colouring-#{page.id}.webp",
                            content_type: "image/webp")
      page.broadcast_replace_to book, target: "colouring_page_#{page.position}", partial: "books/colouring_page",
                                      locals: { page: page }
    rescue StandardError => e
      # One page didn't work: the others still do
      Rails.logger.error("Colouring error: #{e.class} - #{e.message}")
    end
  end
end
