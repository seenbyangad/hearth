require "test_helper"

# Version 6: daily time, bedtime and wiggle breaks
class PlaytimeTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as_kid kids(:leo)
  end

  test "each minute on screen is added to today's time" do
    post playtime_path
    travel 1.minute do
      post playtime_path
    end

    assert_equal 2, kids(:leo).minutes_on(Time.zone.today)
    assert_equal 28, response.parsed_body["minutes_left"]
  end

  test "sending 'still playing' many times in a row doesn't count extra" do
    post playtime_path
    5.times { post playtime_path }

    assert_equal 1, kids(:leo).minutes_on(Time.zone.today)
  end

  test "when the daily time is used up, the village sends the child to Goodnight" do
    kids(:leo).screen_times.create!(day: Time.zone.today, seconds: 30 * 60)

    get root_path
    assert_redirected_to goodnight_path
    follow_redirect!
    assert_select "h1", text: "That's all for today, Leo!"

    # The heartbeat says so too
    post playtime_path
    assert response.parsed_body["goodnight"]
  end

  test "a grown-up can still type the PIN when the time is up" do
    kids(:leo).screen_times.create!(day: Time.zone.today, seconds: 30 * 60)

    get grown_ups_path
    assert_response :success
  end

  test "at bedtime, the friends say goodnight" do
    users(:angad).update!(bedtime_from: "19:30", bedtime_to: "07:00")

    travel_to Time.zone.parse("2026-12-08 20:15") do
      get root_path
      assert_redirected_to goodnight_path
      follow_redirect!
      assert_select "h1", text: "Goodnight, Leo!"
    end

    travel_to Time.zone.parse("2026-12-09 08:00") do
      get root_path
      assert_response :success
    end
  end

  test "bedtime uses the family's time zone" do
    users(:angad).update!(bedtime_from: "19:30", bedtime_to: "07:00")
    cookies[:time_zone] = "Asia/Tokyo" # 12:00 in London is 21:00 in Tokyo

    travel_to Time.zone.parse("2026-12-08 12:00 UTC") do
      get root_path
      assert_redirected_to goodnight_path
    end
  end

  test "after 20 minutes in a row, it's time for a wiggle break (and then not again straight away)" do
    post playtime_path
    assert_not response.parsed_body["wiggle_break"]

    breaks = []
    start = Time.current
    (1..21).each do |minute|
      travel_to start + minute.minutes do
        post playtime_path
        breaks << minute if response.parsed_body["wiggle_break"]
      end
    end

    assert_equal [20], breaks # at minute 20, and not again at minute 21
  end

  test "the parent sets the bedtime in the Parent corner" do
    sign_in_as_parent users(:angad)

    patch parent_path, params: { user: { bedtime_from: "19:30", bedtime_to: "07:00" } }

    assert_equal "19:30", users(:angad).reload.bedtime_from
    patch parent_path, params: { user: { bedtime_from: "late", bedtime_to: "07:00" } }
    assert_match "must look like", flash[:alert]
  end
end
