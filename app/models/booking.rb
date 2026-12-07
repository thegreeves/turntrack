class Booking < ApplicationRecord
  belongs_to :property
  belongs_to :calendar_feed
  has_one :departing_turnover, class_name: "Turnover", foreign_key: :departing_booking_id, dependent: :destroy
  has_many :arriving_turnovers, class_name: "Turnover", foreign_key: :arriving_booking_id, dependent: :nullify

  # reserved: a guest stay. blocked: dates the host closed (no cleaning needed).
  # cancelled: was in the feed before and has disappeared.
  enum :status, { reserved: "reserved", blocked: "blocked", cancelled: "cancelled" }, validate: true

  validates :uid, :check_in, :check_out, presence: true
  validate :check_out_after_check_in

  def nights
    (check_out - check_in).to_i
  end

  private
    def check_out_after_check_in
      errors.add(:check_out, "must be after check-in") if check_in && check_out && check_out <= check_in
    end
end
