require "test_helper"

class KidTest < ActiveSupport::TestCase
  test "a child needs a name, an age from 4 to 12 and one of our animals" do
    kid = Kid.new(user: users(:angad), name: "", age: 13, avatar: "🚗")

    assert_not kid.valid?
    assert kid.errors[:name].any?
    assert kid.errors[:age].any?
    assert kid.errors[:avatar].any?
  end

  test "two children in a family can't have the same name, but another family can use it" do
    assert_not Kid.new(user: users(:angad), name: "mia", age: 5, avatar: "🐸").valid?
    assert Kid.new(user: users(:sam), name: "Mia", age: 5, avatar: "🐸").valid?
  end

  test "age groups: little (4 to 6), middle (7 to 9) and big (10 to 12)" do
    assert_equal "little", Kid.new(age: 4).age_group
    assert_equal "little", Kid.new(age: 6).age_group
    assert_equal "middle", Kid.new(age: 7).age_group
    assert_equal "big", Kid.new(age: 12).age_group
  end

  test "friends: the village minus the ones turned off, plus approved characters" do
    leo = kids(:leo)
    assert_includes leo.friends, mentors(:bao)
    assert_includes leo.friends, mentors(:olive)

    leo.update!(allowed_friend_ids: [mentors(:pepper).id])
    assert_not_includes leo.friends, mentors(:bao)

    mentors(:olive).update!(approved_at: nil)
    assert_not_includes leo.friends, mentors(:olive)
  end

  test "Mia can't see Leo's characters" do
    assert_not_includes kids(:mia).friends, mentors(:olive)
  end

  test "bedtime: over midnight and in the same day" do
    parent = User.new(bedtime_from: "19:30", bedtime_to: "07:00")
    assert parent.bedtime?(Time.zone.parse("2026-12-08 21:00"))
    assert parent.bedtime?(Time.zone.parse("2026-12-08 06:59"))
    assert_not parent.bedtime?(Time.zone.parse("2026-12-08 07:00"))
    assert_not parent.bedtime?(Time.zone.parse("2026-12-08 12:00"))

    nap = User.new(bedtime_from: "13:00", bedtime_to: "14:00")
    assert nap.bedtime?(Time.zone.parse("2026-12-08 13:30"))
    assert_not nap.bedtime?(Time.zone.parse("2026-12-08 15:00"))

    assert_not User.new.bedtime?(Time.zone.now) # no bedtime set
  end
end
