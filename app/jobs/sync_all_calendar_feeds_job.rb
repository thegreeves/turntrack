# Runs every 30 minutes (config/recurring.yml). Spreads feed fetches over a few
# minutes so TurnTrack never hits Airbnb with a burst of requests.
class SyncAllCalendarFeedsJob < ApplicationJob
  queue_as :default

  SPREAD = 5.minutes

  def perform
    CalendarFeed.joins(:property).merge(Property.active).find_each do |feed|
      SyncCalendarFeedJob.set(wait: rand(SPREAD.to_i).seconds).perform_later(feed)
    end
  end
end
