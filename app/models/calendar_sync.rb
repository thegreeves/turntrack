require "net/http"
require "ipaddr"

# Pulls one iCal feed, saves its events as bookings, then rebuilds the
# property's turnovers. Safe to run any number of times.
class CalendarSync
  class FetchError < StandardError; end

  BLOCKED_SUMMARY = /not available|unavailable|blocked|closed/i
  MAX_BYTES = 5.megabytes
  MAX_REDIRECTS = 3
  TIMEOUT = 10

  Result = Data.define(:status, :bookings_seen, :bookings_cancelled, :turnovers)

  attr_reader :feed

  # fetcher: anything that responds to call(feed) and returns [status, body, headers].
  # Tests pass a lambda; production uses HTTP.
  def initialize(feed, fetcher: method(:http_fetch), now: Time.current)
    @feed = feed
    @fetcher = fetcher
    @now = now
  end

  def call
    status, body, headers = @fetcher.call(feed)

    if status == :not_modified
      feed.record_success!(status: "not_modified")
      return Result.new(status: :not_modified, bookings_seen: 0, bookings_cancelled: 0, turnovers: nil)
    end

    events = parse(body)
    seen_ids, cancelled = nil, 0

    Booking.transaction do
      seen_ids = events.map { |event| upsert_booking(event).id }
      cancelled = cancel_missing_bookings(seen_ids)
      feed.update!(etag: headers["etag"], last_modified: headers["last-modified"])
    end

    turnovers = TurnoverReconciler.new(feed.property, today: @now.in_time_zone(feed.property.time_zone).to_date).call
    feed.record_success!
    Result.new(status: :ok, bookings_seen: seen_ids.size, bookings_cancelled: cancelled, turnovers: turnovers)
  rescue FetchError, Icalendar::Parser::ParseError, ArgumentError, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, Net::HTTPBadResponse => e
    feed.record_failure!(e.message)
    Result.new(status: :error, bookings_seen: 0, bookings_cancelled: 0, turnovers: nil)
  end

  private
    Event = Data.define(:uid, :check_in, :check_out, :summary, :description)

    def parse(body)
      raise FetchError, "That link didn't return a calendar. Check that you copied the export link." unless body.to_s.include?("BEGIN:VCALENDAR")

      calendars = Icalendar::Calendar.parse(body)
      calendars.flat_map(&:events).filter_map do |event|
        check_in = to_date(event.dtstart)
        next unless check_in
        check_out = to_date(event.dtend) || check_in + 1
        check_out = check_in + 1 if check_out <= check_in
        uid = event.uid.to_s.presence || Digest::SHA256.hexdigest("#{check_in}|#{check_out}|#{event.summary}")
        Event.new(uid:, check_in:, check_out:, summary: event.summary.to_s, description: event.description.to_s)
      end
    end

    def to_date(value)
      return nil if value.nil?
      value.respond_to?(:to_date) ? value.to_date : Date.parse(value.to_s)
    end

    def upsert_booking(event)
      booking = feed.bookings.find_or_initialize_by(uid: event.uid)
      booking.assign_attributes(
        property: feed.property,
        check_in: event.check_in,
        check_out: event.check_out,
        summary: event.summary.truncate(255),
        status: event.summary.match?(BLOCKED_SUMMARY) ? :blocked : :reserved,
        last_seen_at: @now,
        raw: { summary: event.summary, description: event.description.truncate(2000) }
      )
      booking.save!
      booking
    end

    # A future booking that vanished from the feed was cancelled or moved.
    # Past bookings drop off feeds on their own, so they are left alone.
    def cancel_missing_bookings(seen_ids)
      today = @now.in_time_zone(feed.property.time_zone).to_date
      feed.bookings.where.not(id: seen_ids).where.not(status: :cancelled).where(check_out: today..)
        .update_all(status: "cancelled", updated_at: @now)
    end

    # Calendar links are typed in by users, so never let one reach a private address.
    def ensure_public_host!(host)
      addresses = Addrinfo.getaddrinfo(host, nil, nil, :STREAM).map(&:ip_address).uniq
      private = addresses.any? do |address|
        ip = IPAddr.new(address)
        ip.private? || ip.loopback? || ip.link_local? || ip.to_s == "0.0.0.0"
      end
      raise FetchError, "That calendar link points to a private address" if addresses.empty? || private
    end

    def http_fetch(feed, url = feed.url, redirects = 0)
      uri = URI.parse(url)
      raise FetchError, "Calendar links must start with http:// or https://" unless uri.is_a?(URI::HTTP)
      ensure_public_host!(uri.host)

      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = "TurnTrack calendar sync (+https://turntrack.io)"
      request["If-None-Match"] = feed.etag if feed.etag.present?
      request["If-Modified-Since"] = feed.last_modified if feed.last_modified.present?

      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
        http.request(request) do |response|
          case response
          when Net::HTTPNotModified
            return [ :not_modified, nil, {} ]
          when Net::HTTPRedirection
            raise FetchError, "Too many redirects" if redirects >= MAX_REDIRECTS
            return http_fetch(feed, URI.join(url, response["location"]).to_s, redirects + 1)
          when Net::HTTPSuccess
            body = +""
            response.read_body do |chunk|
              body << chunk
              raise FetchError, "Calendar is too large" if body.bytesize > MAX_BYTES
            end
            return [ :ok, body, { "etag" => response["etag"], "last-modified" => response["last-modified"] } ]
          else
            raise FetchError, "The calendar link returned HTTP #{response.code}"
          end
        end
      end
    end
end
