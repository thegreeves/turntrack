class CalendarFeed < ApplicationRecord
  FAILURES_BEFORE_ALERT = 3

  belongs_to :property
  has_many :bookings, dependent: :destroy

  enum :source, { airbnb: "airbnb", vrbo: "vrbo", booking_com: "booking_com", other: "other" }, validate: true

  encrypts :url

  normalizes :url, with: ->(url) { url.strip.sub(/\Awebcal:\/\//i, "https://") }

  validates :url, presence: true, format: { with: %r{\Ahttps?://\S+\z}i, message: "must be a calendar link starting with https://" }

  scope :ok, -> { where(last_status: "ok") }

  def source_label
    { "airbnb" => "Airbnb", "vrbo" => "Vrbo", "booking_com" => "Booking.com", "other" => "Other" }[source]
  end

  def sync!
    CalendarSync.new(self).call
  end

  def healthy?
    last_status.in?([ nil, "ok", "not_modified" ])
  end

  def record_success!(status: "ok")
    update!(last_status: status, last_error: nil, last_synced_at: Time.current, failure_count: 0)
  end

  def record_failure!(message)
    update!(last_status: "error", last_error: message.to_s.truncate(500), last_synced_at: Time.current,
      failure_count: failure_count + 1)
  end
end
