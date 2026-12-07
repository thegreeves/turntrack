class TurnoverEvent < ApplicationRecord
  belongs_to :turnover
  belongs_to :user, optional: true

  def description
    case action
    when "created" then "Turnover created from the calendar"
    when "rescheduled" then "Moved from #{data["from"]} to #{data["to"]} after a booking change"
    when "cancelled" then "Cancelled: the booking was removed from the calendar"
    when "restored" then "Restored: the booking is back on the calendar"
    else action.humanize
    end
  end
end
