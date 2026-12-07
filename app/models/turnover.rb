class Turnover < ApplicationRecord
  belongs_to :property
  belongs_to :departing_booking, class_name: "Booking"
  belongs_to :arriving_booking, class_name: "Booking", optional: true
  belongs_to :cleaning_org, class_name: "Organization", optional: true
  belongs_to :assignee, class_name: "User", optional: true
  has_many :events, -> { order(:created_at) }, class_name: "TurnoverEvent", dependent: :delete_all

  enum :status, {
    unassigned: "unassigned", assigned: "assigned", accepted: "accepted",
    in_progress: "in_progress", done: "done", cancelled: "cancelled"
  }, validate: true

  scope :not_cancelled, -> { where.not(status: :cancelled) }
  scope :chronological, -> { order(:starts_at) }
  scope :upcoming, -> { where(date: Date.current..).chronological }
  scope :within, ->(range) { where(date: range).chronological }
  scope :needs_cleaner, -> { where(status: :unassigned) }

  def log!(action, user: nil, **data)
    events.create!(action: action, user: user, data: data)
  end

  def open?
    !done? && !cancelled?
  end

  def status_label
    status.humanize
  end
end
