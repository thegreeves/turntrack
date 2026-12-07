class Property < ApplicationRecord
  COLORS = %w[emerald sky violet amber rose teal indigo orange].freeze

  belongs_to :organization
  belongs_to :default_cleaning_org, class_name: "Organization", optional: true
  has_many :calendar_feeds, dependent: :destroy
  has_many :bookings, dependent: :destroy
  has_many :turnovers, dependent: :destroy

  encrypts :access_notes

  # Checkout and check-in are wall-clock times in the property's own zone, not instants.
  self.skip_time_zone_conversion_for_attributes = %i[ checkout_time checkin_time ]

  # Form-only fields for connecting a calendar while adding the property.
  attr_accessor :calendar_url, :calendar_source

  attribute :time_zone, :string, default: -> { "Eastern Time (US & Canada)" }

  validates :name, presence: true, length: { maximum: 100 }
  validates :color, inclusion: { in: COLORS }
  validates :time_zone, inclusion: { in: ActiveSupport::TimeZone.all.map(&:name) }
  validate :belongs_to_a_host

  scope :active, -> { where(archived_at: nil) }
  scope :alphabetical, -> { order(:name) }

  def archive!
    update!(archived_at: Time.current)
  end

  def archived?
    archived_at.present?
  end

  # The moment a guest checks out (or in) on a given date, in the property's own time zone.
  def checkout_at(date) = local_time(date, checkout_time)
  def checkin_at(date) = local_time(date, checkin_time)

  def next_turnover
    turnovers.not_cancelled.upcoming.first
  end

  private
    def local_time(date, time_of_day)
      ActiveSupport::TimeZone[time_zone].local(date.year, date.month, date.day, time_of_day.hour, time_of_day.min)
    end

    def belongs_to_a_host
      errors.add(:organization, "must be a host account") if organization && !organization.host?
    end
end
