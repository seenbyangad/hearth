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

  test "if the character is deleted while Hearth draws, no picture is saved" do
    owl = FakeImage.new(file_fixture("owl.webp").binread)
    olive_id = @olive.id
    # The user deletes Olive during the minute the image model is drawing
    paint_then_delete = lambda do |*_args, **_options|
      Mentor.find(olive_id).destroy
      owl
    end

    assert_no_difference "ActiveStorage::Blob.count" do
      with_fake_method(RubyLLM, :paint, paint_then_delete) do
        DrawCharacterJob.perform_now(@olive)
      end
    end
  end

  test "if the character is deleted before Hearth starts drawing, the job quietly does nothing" do
    DrawCharacterJob.perform_later(@olive)
    @olive.destroy

    assert_nothing_raised { perform_enqueued_jobs }
  end

  test "a name with no letters still gets a file name" do
    @olive.update!(name: "🦉")
    owl = FakeImage.new(file_fixture("owl.webp").binread)

    with_fake_method(RubyLLM, :paint, ->(*_args, **_options) { owl }) do
      DrawCharacterJob.perform_now(@olive)
    end

    assert_equal "character.webp", @olive.reload.photo.filename.to_s
  end
end
