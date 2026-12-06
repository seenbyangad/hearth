require "test_helper"

class DrawCharacterJobTest < ActiveJob::TestCase
  # A pretend picture from the image model (a tiny owl, see test/fixtures/files/owl.webp)
  FakeImage = Struct.new(:bytes) do
    def to_blob
      bytes
    end
  end

  setup do
    @olive = mentors(:olive)
    @olive.update!(photo_status: "drawing")
  end

  test "draws the picture from the character's look, saves it and marks it ready" do
    requests = []
    owl = FakeImage.new(file_fixture("owl.webp").binread)
    fake_paint = lambda do |prompt, **options|
      requests << { prompt: prompt, options: options }
      owl
    end

    with_fake_method(RubyLLM, :paint, fake_paint) do
      DrawCharacterJob.perform_now(@olive)
    end

    @olive.reload
    assert @olive.photo.attached?
    assert_equal "image/webp", @olive.photo.content_type
    assert_equal "ready", @olive.photo_status
    assert_includes requests.first[:prompt], "A sleepy owl with round glasses"
    assert_equal "gpt-image-2", requests.first[:options][:model]
    assert_equal "low", requests.first[:options][:provider_options][:quality]
  end

  test "if the image model fails, the character is marked failed and nothing breaks" do
    broken_paint = ->(*_args, **_options) { raise RubyLLM::Error, "This description was refused" }

    with_fake_method(RubyLLM, :paint, broken_paint) do
      DrawCharacterJob.perform_now(@olive)
    end

    @olive.reload
    assert_not @olive.photo.attached?
    assert_equal "failed", @olive.photo_status
  end
end
