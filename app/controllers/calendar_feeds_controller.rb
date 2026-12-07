class CalendarFeedsController < ApplicationController
  before_action :set_property, only: :create
  before_action :set_feed, only: %i[ destroy sync ]

  def create
    @feed = @property.calendar_feeds.new(feed_params)
    authorize @feed
    if @feed.save
      result = @feed.sync!
      if result.status == :error
        redirect_to @property, alert: "Calendar added, but the first sync failed: #{@feed.last_error}"
      else
        redirect_to @property, notice: "Calendar connected and synced."
      end
    else
      redirect_to @property, alert: @feed.errors.full_messages.to_sentence
    end
  end

  def destroy
    @feed.destroy!
    redirect_to @feed.property, notice: "Calendar removed. Its bookings and turnovers were removed too.", status: :see_other
  end

  def sync
    result = @feed.sync!
    if result.status == :error
      redirect_to @feed.property, alert: "Sync failed: #{@feed.last_error}"
    else
      redirect_to @feed.property, notice: "Synced just now."
    end
  end

  private
    def set_property
      @property = policy_scope(Property).find(params[:property_id])
    end

    def set_feed
      @feed = CalendarFeed.find(params[:id])
      authorize @feed
    end

    def feed_params
      params.expect(calendar_feed: [ :url, :source ])
    end
end
