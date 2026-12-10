ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# A pretend AI chat, so tests never call OpenAI (they stay free, fast and give the same answer every time).
# It answers with the text we give it. When streaming, it sends the answer in small pieces, spaces included.
class FakeLLMChat
  Chunk = Struct.new(:content)

  attr_reader :instructions, :messages

  def initialize(answer)
    @answer = answer
    @messages = []
  end

  def with_instructions(text)
    @instructions = text
    self
  end

  def with_temperature(_temperature)
    self
  end

  # The fixed answer shape (see app/models/character_writer.rb): we keep it so tests can check it
  def with_schema(schema)
    @schema = schema
    self
  end

  def with_max_output_tokens(_tokens)
    self
  end

  def add_message(role:, content:)
    @messages << { role: role, content: content }
  end

  # Without a block: the whole answer at once.
  # With a block (streaming): "Breathe in slowly" is sent as "Breathe", " ", "in", " ", "slowly"
  def complete
    return Chunk.new(@answer) unless block_given?

    @answer.scan(/\S+|\s+/).each { |piece| yield Chunk.new(piece) }
    Chunk.new(@answer)
  end

  def ask(text)
    @messages << { role: :user, content: text }
    Chunk.new(@answer)
  end
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Swaps a method for a fake one while the block runs, then puts the real one back.
    # Example: with_fake_method(RubyLLM, :chat, ->(**) { FakeLLMChat.new("Hi!") }) { ... }
    # Careful: inside the fake, `self` is the object (RubyLLM), so prepare test data (like file_fixture) before.
    def with_fake_method(object, method_name, fake)
      original = object.method(method_name)
      object.define_singleton_method(method_name, fake)
      yield
    ensure
      object.define_singleton_method(method_name, original)
    end
  end
end

# The safety net (Guardian and SafetyCheck) calls OpenAI too. In page tests and job tests, it says "all fine"
# by default, so tests about other things don't need to think about it (and never call OpenAI).
# Safety tests swap these for other answers. test/models/safety_test.rb tests the real ones.
module FakeSafetyNet
  extend ActiveSupport::Concern

  included do
    setup do
      @real_guardian_check = Guardian.method(:check)
      @real_answer_ok = SafetyCheck.method(:answer_ok?)
      Guardian.define_singleton_method(:check) { |*_args, **_options| { "level" => "ok", "parent_note" => "" } }
      SafetyCheck.define_singleton_method(:answer_ok?) { |*_args| true }
    end

    teardown do
      Guardian.define_singleton_method(:check, @real_guardian_check)
      SafetyCheck.define_singleton_method(:answer_ok?, @real_answer_ok)
    end
  end
end

module ActiveJob
  class TestCase
    include FakeSafetyNet
  end
end

module ActionDispatch
  class IntegrationTest
    include FakeSafetyNet

    # Lets tests log in with sign_in(users(:angad))
    include Devise::Test::IntegrationHelpers

    # Logs in as the child's parent and taps the child's face on "Who's playing?" (kid mode).
    # Logging in with Devise's sign_in skips our "after login" step, so we open parent mode with the password first.
    def sign_in_as_kid(kid)
      sign_in kid.user
      post grown_ups_path, params: { password: "password" }
      post play_kid_path(kid)
    end

    # Logs in as a parent, in parent mode (the Parent corner)
    def sign_in_as_parent(user)
      sign_in user
      post grown_ups_path, params: { password: "password" }
    end
  end
end
