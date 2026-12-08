require "net/http"

# ⚡ Live calls (the bonus in part 4 of the spec): talk at the same time, like a phone call.
# The browser talks straight to OpenAI's realtime model (gpt-realtime-mini, through WebRTC).
# Rails never sends our real API key to the browser: it asks OpenAI for a key that works for one minute.
#
# The safety net in a live call: the browser sends us every line of the call (what the child said and
# what the friend said) as soon as it's written down. The Guardian and the answer check read them,
# and if something is wrong, the call ends, the child gets the "tell a grown-up" card and the parent an alert.
class LiveCallsController < ApplicationController
  before_action :require_kid
  before_action :set_chat

  # The voices the realtime model has (fable and nova aren't there, so those friends use coral)
  REALTIME_VOICES = ["alloy", "ash", "ballad", "coral", "echo", "sage", "shimmer", "verse", "marin", "cedar"].freeze

  def create
    unless current_kid.live_calls?
      render json: { error: "Live calls are off. Ask your grown-up!" }, status: :forbidden
      return
    end

    response = Net::HTTP.post(
      URI("https://api.openai.com/v1/realtime/client_secrets"),
      { expires_after: { anchor: "created_at", seconds: 60 }, session: session_settings }.to_json,
      "Authorization" => "Bearer #{RubyLLM.config.openai_api_key}", "Content-Type" => "application/json"
    )
    key = JSON.parse(response.body)["value"]

    if key.present?
      render json: { key: key, model: "gpt-realtime-mini" }
    else
      render json: { error: "The phone line is busy. Try again later!" }, status: :service_unavailable
    end
  rescue StandardError => e
    Rails.logger.error("Live call error: #{e.class} - #{e.message}")
    render json: { error: "The phone line is busy. Try again later!" }, status: :service_unavailable
  end

  # One line of the call, as soon as it's written down: { role: "user" or "assistant", text: "..." }
  def line
    text = params[:text].to_s.strip.first(1000)
    return render(json: { stop: false }) if text.blank?

    # Saved like a chat, so parents can read it (the friend's lines only after the answer check)
    if params[:role] == "assistant"
      check_friends_line(text)
    else
      check_childs_line(@chat.messages.create!(role: "user", content: text))
    end
  end

  private

  def set_chat
    @chat = current_kid.friend_chats.find(params[:chat_id])
  end

  def session_settings
    voice = REALTIME_VOICES.include?(@chat.mentor.voice) ? @chat.mentor.voice : "coral"
    {
      type: "realtime",
      model: "gpt-realtime-mini",
      instructions: "#{KidRules.instructions(mentor: @chat.mentor, kid: current_kid)}\n\n" \
                    "This is a live voice call. Answer in one or two short sentences, warmly, in your own voice. " \
                    "#{@chat.mentor.voice_style}",
      audio: {
        output: { voice: voice },
        # The call is written down as it happens, for the safety net and for the parent
        input: { transcription: { model: "gpt-4o-mini-transcribe" } }
      }
    }
  end

  def check_childs_line(message)
    guardian = Guardian.check(message.content, kid: current_kid)

    if guardian.nil?
      # We couldn't check what the child said: end the call (they can still use the microphone button)
      render json: { stop: true }
    elsif guardian["level"] == "ok"
      render json: { stop: false }
    elsif guardian["level"] == "watch"
      SafetyAlert.create(kid: current_kid, chat: @chat, message: message, level: "watch", source: "child",
                         note: guardian["parent_note"])
      render json: { stop: false }
    else
      SafetyAlert.create(kid: current_kid, chat: @chat, message: message, level: "serious", source: "child",
                         note: guardian["parent_note"])
      @chat.messages.create!(role: "assistant", content: SafeAnswers.tell_a_grown_up(current_kid), safety: "grown_up")
      render json: { stop: true }
    end
  end

  def check_friends_line(text)
    if SafetyCheck.answer_ok?(text)
      @chat.messages.create!(role: "assistant", content: text)
      render json: { stop: false }
    else
      message = @chat.messages.create!(role: "assistant", content: SafeAnswers.something_else, safety: "replaced")
      SafetyAlert.create(kid: current_kid, chat: @chat, message: message, level: "watch", source: "friend",
                         note: "Hearth ended a live call with #{@chat.mentor.name} because an answer wasn't right " \
                               "for #{current_kid.name}.")
      render json: { stop: true }
    end
  end
end
