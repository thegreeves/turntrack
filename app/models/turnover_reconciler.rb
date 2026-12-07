# Rebuilds a property's turnovers from its bookings: one turnover per reserved
# checkout. Creates new ones, moves ones whose dates changed, links the next
# arrival, and cancels ones whose booking went away. Never deletes a turnover.
class TurnoverReconciler
  LOOKBACK = 7.days

  Summary = Data.define(:created, :rescheduled, :cancelled, :restored)

  def initialize(property, today: Date.current)
    @property = property
    @today = today
  end

  def call
    counts = Hash.new(0)

    Turnover.transaction do
      reserved = @property.bookings.reserved.where(check_out: (@today - LOOKBACK)..).order(:check_in, :check_out).to_a
      arrivals = @property.bookings.reserved.order(:check_in).to_a

      reserved.each do |booking|
        arriving = arrivals.find { |other| other.id != booking.id && other.check_in >= booking.check_out }
        counts[sync_turnover(booking, arriving)] += 1
      end

      counts[:cancelled] += cancel_orphans
    end

    Summary.new(created: counts[:created], rescheduled: counts[:rescheduled], cancelled: counts[:cancelled], restored: counts[:restored])
  end

  private
    def sync_turnover(booking, arriving)
      turnover = @property.turnovers.find_or_initialize_by(departing_booking: booking)
      return :unchanged if turnover.done?

      date = booking.check_out
      same_day = arriving.present? && arriving.check_in == date
      starts_at = @property.checkout_at(date)
      ends_at = arriving ? @property.checkin_at(arriving.check_in) : starts_at.end_of_day

      outcome =
        if turnover.new_record? then :created
        elsif turnover.cancelled? then :restored
        elsif turnover.date != date then :rescheduled
        else :unchanged
        end
      previous_date = turnover.date

      turnover.assign_attributes(date:, starts_at:, ends_at:, same_day:, arriving_booking: arriving)
      if turnover.new_record? || turnover.cancelled?
        turnover.cleaning_org ||= @property.default_cleaning_org
        turnover.status = turnover.cleaning_org ? :assigned : :unassigned
      end
      turnover.save!

      case outcome
      when :created then turnover.log!("created")
      when :restored then turnover.log!("restored")
      when :rescheduled then turnover.log!("rescheduled", from: previous_date.to_s, to: date.to_s)
      end
      outcome
    end

    def cancel_orphans
      orphans = @property.turnovers.joins(:departing_booking)
        .where.not(bookings: { status: "reserved" })
        .where.not(status: %w[cancelled done])
      orphans.each do |turnover|
        turnover.update!(status: :cancelled)
        turnover.log!("cancelled")
      end
      orphans.size
    end
end
