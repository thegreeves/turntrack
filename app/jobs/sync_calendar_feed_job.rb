class SyncCalendarFeedJob < ApplicationJob
  queue_as :default
  limits_concurrency to: 1, key: ->(feed) { "calendar_feed_#{feed.id}" } if respond_to?(:limits_concurrency)

  def perform(feed)
    feed.sync!
  end
end
