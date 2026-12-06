require "test_helper"

class MentorTest < ActiveSupport::TestCase
  # A helper that builds a character for Angad, with every field filled in
  def new_character(fields = {})
    Mentor.new({
      name: "Rex",
      specialty: "Fitness",
      tagline: "One push-up at a time.",
      personality: "A bouncy dinosaur who cheers loudly.",
      appearance: "A small green dinosaur in a headband",
      user: users(:angad)
    }.merge(fields))
  end

  test "a village mentor has no user" do
    assert_not mentors(:bao).character?
  end

  test "a character belongs to the user who made it" do
    assert mentors(:olive).character?
    assert_includes users(:angad).characters, mentors(:olive)
  end

  test "a character with every field filled in is valid" do
    assert new_character.valid?
  end

  test "a character needs a personality, a look and a motto" do
    character = new_character(personality: "", appearance: "", tagline: "")

    assert_not character.valid?
    assert character.errors[:personality].any?
    assert character.errors[:appearance].any?
    assert character.errors[:tagline].any?
  end

  test "Hearth writes the character's AI instructions from the form, with the safety rules" do
    character = new_character
    character.valid?

    assert_includes character.system_prompt, "You are Rex"
    assert_includes character.system_prompt, "helps with Fitness"
    assert_includes character.system_prompt, "A bouncy dinosaur who cheers loudly."
    assert_includes character.system_prompt, "never claim to be a real person"
    assert_includes character.system_prompt, "crisis helpline"
  end

  test "two village mentors can't have the same name" do
    copy = Mentor.new(name: "Bao", specialty: "Calm", system_prompt: "You are Bao.")
    assert_not copy.valid?
  end

  test "my character can have the same name as a village mentor" do
    assert new_character(name: "Bao").valid?
  end

  test "two of my characters can't have the same name" do
    assert_not new_character(name: "Olive").valid?
  end

  test "a user can have at most 10 characters" do
    9.times { |i| new_character(name: "Rex #{i}").save! } # Angad already has Olive, so this makes 10

    eleventh = new_character(name: "One too many")

    assert_not eleventh.valid?
    assert_match "up to 10 characters", eleventh.errors.full_messages.to_sentence
  end

  test "deleting a user deletes their characters" do
    assert_difference("Mentor.count", -1) do
      users(:angad).destroy
    end
  end
end
