require "test_helper"

class CharacterPicturesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @olive = mentors(:olive)
  end

  test "creating a character starts drawing its picture" do
    sign_in_as_kid kids(:leo)

    assert_enqueued_with(job: DrawCharacterJob) do
      post mentors_path, params: { mentor: { name: "Rex", specialty: "Fitness", tagline: "One push-up at a time.",
                                             personality: "A bouncy dinosaur.", appearance: "A small green dinosaur" } }
    end

    assert Mentor.find_by(name: "Rex").drawing?
  end

  test "while drawing, the page says so and shows the letter" do
    sign_in_as_kid kids(:leo)
    @olive.update!(photo_status: "drawing")

    get mentor_path(@olive)

    assert_select ".profile-photo", text: /Drawing Olive/
    assert_select ".mentor-avatar-letter.mentor-avatar-drawing", text: "O"
  end

  test "when the picture is ready, the page shows it" do
    sign_in_as_kid kids(:leo)
    @olive.photo.attach(io: file_fixture("owl.webp").open, filename: "olive.webp", content_type: "image/webp")
    @olive.update!(photo_status: "ready")

    get mentor_path(@olive)

    assert_select ".profile-photo img[alt='Olive']"
  end

  test "if drawing failed, the page says how to try again" do
    sign_in_as_kid kids(:leo)
    @olive.update!(photo_status: "failed")

    get mentor_path(@olive)

    assert_select ".profile-photo", text: /couldn't draw Olive/
  end

  test "Draw again draws a new picture" do
    sign_in_as_kid kids(:leo)
    @olive.update!(photo_status: "ready")

    assert_enqueued_with(job: DrawCharacterJob) do
      post redraw_mentor_path(@olive)
    end

    assert @olive.reload.drawing?
  end

  test "Draw again does nothing while Hearth is already drawing" do
    sign_in_as_kid kids(:leo)
    @olive.update!(photo_status: "drawing")

    assert_no_enqueued_jobs(only: DrawCharacterJob) do
      post redraw_mentor_path(@olive)
    end
  end

  test "I can't redraw someone else's character" do
    sign_in_as_kid kids(:zoe)

    assert_no_enqueued_jobs(only: DrawCharacterJob) do
      post redraw_mentor_path(@olive)
    end

    assert_response :not_found
  end
end
