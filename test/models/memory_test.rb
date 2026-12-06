require "test_helper"

class MemoryTest < ActiveSupport::TestCase
  test "a memory needs some content" do
    memory = Memory.new(content: "", user: users(:angad), mentor: mentors(:bao))
    assert_not memory.valid?
  end

  test "deleting a user deletes their memories" do
    assert_difference("Memory.count", -1) do
      users(:angad).destroy
    end
  end
end
