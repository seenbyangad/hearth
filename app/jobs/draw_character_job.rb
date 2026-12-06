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

    # Drawing takes about a minute. If the character was deleted in the meantime, there's nothing to save.
    return unless Mentor.exists?(mentor.id)

    # The file is named after the character, like "olive.webp" ("character.webp" if the name has no letters, like "🦉")
    filename = "#{mentor.name.parameterize.presence || 'character'}.webp"
    mentor.photo.attach(io: StringIO.new(image.to_blob), filename: filename, content_type: "image/webp")
    mentor.update(photo_status: "ready")
    mentor.broadcast_photo
  rescue StandardError => e
    # For example: no internet, or the image model refused the description
    Rails.logger.error("Drawing error: #{e.class} - #{e.message}")
    mentor.update(photo_status: "failed")
    mentor.broadcast_photo
  end
end
