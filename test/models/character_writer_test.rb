require "test_helper"

class CharacterWriterTest < ActiveSupport::TestCase
  test "asks for the fixed answer shape and returns the fields" do
    fake_ai = FakeLLMChat.new({ name: "Nimble", starters: ["Quiz me"] }.to_json)

    fields = with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      CharacterWriter.write("a sleepy owl")
    end

    assert_equal "Nimble", fields["name"]
    assert_equal ["Quiz me"], fields["starters"]
    assert_equal CharacterWriter::SCHEMA, fake_ai.instance_variable_get(:@schema)
  end

  test "returns nil if the answer isn't proper JSON (for example, cut off in the middle)" do
    fields = with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new('{"name": "Nim') }) do
      CharacterWriter.write("a sleepy owl")
    end

    assert_nil fields
  end
end
