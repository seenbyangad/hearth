require "test_helper"

# Version 6: the Parent corner (alerts, approvals, daily summaries, a child's page, reading chats)
class ParentCornerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  def make_alert(level, note)
    message = Message.create!(chat: chats(:leo_bao), role: "user", content: "a man at the park said...")
    SafetyAlert.create!(kid: kids(:leo), chat: chats(:leo_bao), message: message, level: level,
                        source: "child", note: note)
  end

  test "alerts show what the child said, the serious ones first, until the parent marks them as seen" do
    make_alert("watch", "Leo felt left out.")
    serious = make_alert("serious", "Leo said a man offered him sweets.")
    sign_in_as_parent users(:angad)

    get parent_path
    assert_select ".parent-alert", count: 2
    assert_select ".parent-alert:first-of-type .parent-alert-title", text: /Please talk to Leo/
    assert_select ".parent-alert-quote", text: /a man at the park said/

    patch safety_alert_path(serious)
    assert serious.reload.seen_at
    get parent_path
    assert_select ".parent-alert", count: 1
  end

  test "children can't see or clear alerts" do
    alert = make_alert("serious", "Leo said a man offered him sweets.")
    sign_in_as_kid kids(:leo)

    patch safety_alert_path(alert)

    assert_redirected_to grown_ups_path
    assert_nil alert.reload.seen_at
  end

  test "another family can't clear my alerts" do
    alert = make_alert("serious", "Leo said a man offered him sweets.")
    sign_in_as_parent users(:sam)

    patch safety_alert_path(alert)

    assert_response :not_found
  end

  test "friends waiting for a ✅ show in the Parent corner" do
    mentors(:olive).update!(approved_at: nil)
    sign_in_as_parent users(:angad)

    get parent_path

    assert_select ".parent-waiting-card h3", text: /Olive/
    assert_select "form[action='#{approve_mentor_path(mentors(:olive))}']"
  end

  test "opening the Parent corner writes today's summaries in the background" do
    sign_in_as_parent users(:angad)

    assert_enqueued_jobs 2, only: DailySummaryJob do # Mia and Leo
      get parent_path
    end
  end

  test "the summary is for the family's day, in their time zone" do
    sign_in_as_parent users(:angad)
    cookies[:time_zone] = "Pacific/Auckland"

    travel_to Time.utc(2026, 12, 8, 20, 0) do # already December 9 in Auckland
      get parent_path
    end

    job = enqueued_jobs.find { |enqueued| enqueued["job_class"] == "DailySummaryJob" }
    assert_equal "Pacific/Auckland", job["arguments"].last
  end

  test "DailySummaryJob only reads the messages from that day in the family's time zone" do
    Message.create!(chat: chats(:leo_bao), role: "user", content: "Auckland morning", created_at: Time.utc(2026, 12, 8, 20))
    Message.create!(chat: chats(:leo_bao), role: "user", content: "Auckland yesterday", created_at: Time.utc(2026, 12, 8, 9))
    fake_ai = FakeLLMChat.new("Leo said good morning.")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      DailySummaryJob.perform_now(kids(:leo), Date.new(2026, 12, 9), "Pacific/Auckland")
    end

    assert_includes fake_ai.messages.last[:content], "Auckland morning"
    assert_not_includes fake_ai.messages.last[:content], "Auckland yesterday"
  end

  test "DailySummaryJob writes a short summary, and only again when there are new messages" do
    today = Time.zone.today
    Message.create!(chat: chats(:leo_bao), role: "user", content: "I love frogs")
    fake_ai = FakeLLMChat.new("Leo told Bao all about frogs.")

    with_fake_method(RubyLLM, :chat, ->(**) { fake_ai }) do
      DailySummaryJob.perform_now(kids(:leo), today)
    end
    assert_equal "Leo told Bao all about frogs.", kids(:leo).daily_summaries.find_by(day: today).text
    assert_includes fake_ai.messages.last[:content], "Leo: I love frogs"

    with_fake_method(RubyLLM, :chat, ->(**) { raise "nothing new: no need to ask again" }) do
      DailySummaryJob.perform_now(kids(:leo), today)
    end
  end

  test "a child's page shows their chats and what the friends remember, and Forget works" do
    sign_in_as_parent users(:angad)

    get kid_path(kids(:leo))
    assert_select "h1", text: "Leo"
    assert_select ".parent-row strong", text: "Bao"
    assert_select ".parent-row", text: /Has a spelling test on Friday/

    delete memory_path(memories(:deadlines))
    assert_redirected_to kid_path(kids(:leo))
    assert_not Memory.exists?(memories(:deadlines).id)
  end

  test "a parent can read their child's chat, with the safety net's answers marked" do
    messages(:bao_reply).update!(safety: "grown_up")
    sign_in_as_parent users(:angad)

    get parent_chat_path(chats(:leo_bao))

    assert_select ".parent-line", text: /I have three deadlines this week/
    assert_select ".badge", text: "pre-written answer"
  end

  test "a parent can't read another family's chats, and children can't use the parent view" do
    sign_in_as_parent users(:angad)
    get parent_chat_path(chats(:zoe_bao))
    assert_response :not_found

    sign_in_as_kid kids(:leo)
    get parent_chat_path(chats(:leo_bao))
    assert_redirected_to grown_ups_path
  end
end
