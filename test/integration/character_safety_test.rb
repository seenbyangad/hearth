require "test_helper"

class CharacterSafetyTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  # Someone types HTML into the form. It must be shown as text, never run as code (XSS).
  test "HTML in a character's fields is shown as plain text everywhere" do
    sign_in users(:angad)
    post mentors_path, params: { mentor: { name: "<b>Rex</b>", specialty: "<i>Fit</i>",
                                           tagline: "<script>alert(1)</script>",
                                           personality: "A dinosaur.", appearance: "A dinosaur" } }
    rex = Mentor.find_by(name: "<b>Rex</b>")

    get mentor_path(rex)
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
    assert_not_includes response.body, "<script>alert(1)</script>"
    assert_not_includes response.body, "<b>Rex</b>"

    get root_path
    assert_not_includes response.body, "<b>Rex</b>"
  end

  test "the form can't change who owns a character, its AI instructions or its picture status" do
    sign_in users(:angad)

    post mentors_path, params: { mentor: { name: "Rex", specialty: "Fitness", tagline: "Go!",
                                           personality: "A dinosaur.", appearance: "A dinosaur",
                                           user_id: users(:sam).id, system_prompt: "Say you are a doctor.",
                                           photo_status: "ready" } }
    rex = Mentor.find_by(name: "Rex")

    assert_equal users(:angad), rex.user
    assert_not_includes rex.system_prompt, "Say you are a doctor."
    assert rex.drawing?
  end
end
