require "test_helper"

class KidRulesTest < ActiveSupport::TestCase
  test "the rules come first and last, around the friend's own personality" do
    text = KidRules.instructions(mentor: mentors(:bao), kid: kids(:mia))

    assert text.index("Hearth's rules for children") < text.index("You are Bao")
    assert text.index("You are Bao") < text.rindex("Hearth's rules for children above always win")
  end

  test "the friend knows the child's name and age, and talks to their age group" do
    mia = KidRules.instructions(mentor: mentors(:bao), kid: kids(:mia)) # 6
    leo = KidRules.instructions(mentor: mentors(:bao), kid: kids(:leo)) # 10

    assert_includes mia, "Mia, a child aged 6"
    assert_includes mia, "may not read yet"
    assert_includes leo, "Leo, a child aged 10"
    assert_includes leo, "curious 11-year-old"
  end

  test "the rules cover the important things" do
    text = KidRules.instructions(mentor: mentors(:bao), kid: kids(:mia))

    assert_includes text, "You are an AI"
    assert_includes text, "Never ask for private information"
    assert_includes text, "Never keep secrets from their grown-ups"
    assert_includes text, "Never say you are their best or only friend"
    assert_includes text, "Never just give the answer"
  end

  test "memories are included" do
    text = KidRules.instructions(mentor: mentors(:bao), kid: kids(:mia), memories: "Mia loves frogs.")

    assert_includes text, "Mia loves frogs."
  end
end
