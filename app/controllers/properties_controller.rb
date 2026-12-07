class PropertiesController < ApplicationController
  before_action :set_property, only: %i[ show edit update destroy ]

  def index
    authorize Property
    @properties = policy_scope(Property).active.alphabetical.includes(:calendar_feeds)
  end

  def show
    @turnovers = @property.turnovers.not_cancelled.upcoming.includes(:cleaning_org).limit(30)
    @feeds = @property.calendar_feeds.order(:created_at)
  end

  def new
    @property = current_organization.properties.new(time_zone: current_organization.time_zone)
    authorize @property
  end

  def create
    @property = current_organization.properties.new(property_params)
    authorize @property
    @feed = @property.calendar_feeds.new(url: params.dig(:property, :calendar_url), source: params.dig(:property, :calendar_source).presence || "airbnb") if params.dig(:property, :calendar_url).present?

    if @property.save
      sync_result = @feed&.sync!
      redirect_to @property, **sync_flash(sync_result, created: true)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @property.update(property_params)
      redirect_to @property, notice: "Property saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @property.archive!
    redirect_to properties_path, notice: "#{@property.name} archived. Its calendar no longer syncs.", status: :see_other
  end

  private
    def set_property
      @property = Property.find(params[:id])
      authorize @property
    end

    def property_params
      params.expect(property: [ :name, :address, :time_zone, :checkout_time, :checkin_time, :access_notes, :color ])
    end

    def sync_flash(result, created: false)
      prefix = created ? "Property added. " : ""
      case result&.status
      when nil then { notice: "#{prefix}Add a calendar link to start pulling in bookings." }
      when :error then { alert: "#{prefix}We couldn't read that calendar link: #{@feed.last_error}" }
      else { notice: "#{prefix}Calendar synced: #{helpers.pluralize(@property.turnovers.not_cancelled.upcoming.count, 'upcoming turnover')}." }
      end
    end
end
