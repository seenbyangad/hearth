# Draws a character's picture with OpenAI's image model, in the background (it takes about a minute).
# When it's done, the picture appears on the character's page by itself.
class DrawCharacterJob < ApplicationJob
  queue_as :default

  def perform(mentor)
    # The same soft style as Bao and the other village mentors
    prompt = "A cute character avatar for a cosy village app: #{mentor.appearance}. " \
             "Simple flat illustration, soft pastel colours, gentle rounded shapes, friendly face, " \
             "head and shoulders, centred, plain soft cream background, no text, no letters."

    # gpt-image-2 at low quality is the cheapest model our OpenAI key can use (about $0.006 a picture).
    # WebP keeps the file small.
    image = RubyLLM.paint(prompt, model: "gpt-image-2", size: "1024x1024",
                                  provider_options: { quality: "low", output_format: "webp", output_compression: 80 })

    mentor.photo.attach(io: StringIO.new(image.to_blob), filename: "#{mentor.name.parameterize}.webp",
                        content_type: "image/webp")
    mentor.update(photo_status: "ready")
  rescue StandardError => e
    # For example: no internet, or the image model refused the description
    Rails.logger.error("Drawing error: #{e.class} - #{e.message}")
    mentor.update(photo_status: "failed")
  ensure
    mentor.broadcast_photo
  end
end
