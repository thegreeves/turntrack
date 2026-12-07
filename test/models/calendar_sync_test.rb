require "test_helper"

class CalendarSyncTest < ActiveSupport::TestCase
  setup do
    @feed = calendar_feeds(:cottage_airbnb)
    @property = @feed.property
    @now = Time.zone.parse("2026-12-20 09:00 EST")
    @ics = file_fixture("airbnb.ics").read
  end

  def sync(body = @ics, status: :ok)
    CalendarSync.new(@feed, fetcher: ->(_feed) { [ status, body, { "etag" => "\"v1\"" } ] }, now: @now).call
  end

  test "imports reservations and blocked dates" do
    result = sync
    assert_equal :ok, result.status
    assert_equal 3, @feed.bookings.reserved.count
    assert_equal 1, @feed.bookings.blocked.count
    assert_equal "ok", @feed.reload.last_status
    assert_equal "\"v1\"", @feed.etag
  end

  test "builds one turnover per reserved checkout" do
    sync
    turnovers = @property.turnovers.chronological
    assert_equal [ Date.new(2027, 1, 5), Date.new(2027, 1, 8), Date.new(2027, 1, 15) ], turnovers.map(&:date)
  end

  test "flags same-day turnovers and sets the cleaning window" do
    sync
    same_day = @property.turnovers.find_by(date: Date.new(2027, 1, 5))
    assert same_day.same_day?
    assert_equal Time.zone.parse("2027-01-05 11:00 EST"), same_day.starts_at
    assert_equal Time.zone.parse("2027-01-05 15:00 EST"), same_day.ends_at

    gap = @property.turnovers.find_by(date: Date.new(2027, 1, 8))
    assert_not gap.same_day?
    assert_equal Time.zone.parse("2027-01-10 15:00 EST"), gap.ends_at
  end

  test "running twice changes nothing" do
    sync
    assert_no_difference [ "Booking.count", "Turnover.count", "TurnoverEvent.count" ] do
      sync
    end
  end

  test "cancels the turnover when a future booking disappears" do
    sync
    sync(@ics.sub(/BEGIN:VEVENT\nDTEND;VALUE=DATE:20270115.*?END:VEVENT\n/m, ""))

    turnover = @property.turnovers.find_by(date: Date.new(2027, 1, 15))
    assert turnover.cancelled?
    assert_equal "cancelled", turnover.events.last.action
    assert @feed.bookings.find_by(uid: "1418fb94e984-cccc@airbnb.com").cancelled?
  end

  test "moves the turnover when checkout changes" do
    sync
    sync(@ics.sub("DTEND;VALUE=DATE:20270108", "DTEND;VALUE=DATE:20270109"))

    booking = @feed.bookings.find_by(uid: "1418fb94e984-bbbb@airbnb.com")
    turnover = booking.departing_turnover
    assert_equal Date.new(2027, 1, 9), turnover.date
    assert_equal({ "from" => "2027-01-08", "to" => "2027-01-09" }, turnover.events.last.data)
  end

  test "assigns new turnovers to the property's default cleaning business" do
    @property.update!(default_cleaning_org: organizations(:sparkle))
    sync
    assert @property.turnovers.all?(&:assigned?)
    assert_equal [ organizations(:sparkle) ], @property.turnovers.map(&:cleaning_org).uniq
  end

  test "a not-modified response keeps everything" do
    result = sync(nil, status: :not_modified)
    assert_equal :not_modified, result.status
    assert_equal "not_modified", @feed.reload.last_status
  end

  test "records an error when the link is not a calendar" do
    result = sync("<html>Sign in</html>")
    assert_equal :error, result.status
    assert_equal 1, @feed.reload.failure_count
    assert_match "didn't return a calendar", @feed.last_error
  end

  test "refuses links to private addresses" do
    @feed.update!(url: "http://127.0.0.1:3000/calendar.ics")
    result = CalendarSync.new(@feed).call
    assert_equal :error, result.status
    assert_match "private address", @feed.reload.last_error
  end

  test "checkout times stay as typed whatever the request time zone" do
    Time.use_zone("Pacific Time (US & Canada)") do
      property = Property.find(@property.id)
      assert_equal 11, property.checkout_time.hour
      sync
      assert_equal Time.zone.parse("2027-01-05 11:00 EST"), @property.turnovers.find_by(date: Date.new(2027, 1, 5)).starts_at
    end
  end
end
