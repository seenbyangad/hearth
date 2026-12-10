require "test_helper"

# Version 6: minutes per day, shown to the child, then "That's all for today"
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

  test "a grown-up can still type the password when the time is up" do
    kids(:leo).screen_times.create!(day: Time.zone.today, seconds: 30 * 60)

    get grown_ups_path
    assert_response :success
  end

  test "the child can always see the minutes left today" do
    kids(:leo).screen_times.create!(day: Time.zone.today, seconds: 18 * 60)

    get root_path

    assert_select ".sidebar-time", text: /12 min left today/
  end

  test "the goodnight page says why, and that a grown-up can give more time" do
    kids(:leo).screen_times.create!(day: Time.zone.today, seconds: 30 * 60)

    get goodnight_path

    assert_select ".goodnight-lead", text: /You played for 30 minutes/
    assert_select ".goodnight-grownups", text: /give more time/
  end
end
