module ApplicationHelper
  # Full class names so Tailwind's scanner keeps them.
  PROPERTY_DOT = {
    "emerald" => "bg-emerald-500", "sky" => "bg-sky-500", "violet" => "bg-violet-500", "amber" => "bg-amber-500",
    "rose" => "bg-rose-500", "teal" => "bg-teal-500", "indigo" => "bg-indigo-500", "orange" => "bg-orange-500"
  }.freeze

  STATUS_BADGE = {
    "unassigned" => "bg-amber-50 text-amber-800 ring-amber-200",
    "assigned" => "bg-sky-50 text-sky-800 ring-sky-200",
    "accepted" => "bg-indigo-50 text-indigo-800 ring-indigo-200",
    "in_progress" => "bg-violet-50 text-violet-800 ring-violet-200",
    "done" => "bg-emerald-50 text-emerald-800 ring-emerald-200",
    "cancelled" => "bg-slate-100 text-slate-500 ring-slate-200"
  }.freeze

  def property_dot(property, size: "h-2.5 w-2.5")
    tag.span(class: "inline-block shrink-0 rounded-full #{size} #{PROPERTY_DOT.fetch(property.color, 'bg-slate-400')}")
  end

  def status_badge(turnover)
    tag.span(turnover.status_label, class: "inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ring-1 ring-inset #{STATUS_BADGE.fetch(turnover.status)}")
  end

  def same_day_badge
    tag.span("Same-day", class: "inline-flex items-center rounded-full bg-red-50 px-2 py-0.5 text-xs font-semibold text-red-700 ring-1 ring-inset ring-red-200")
  end

  def turnover_window(turnover)
    zone = turnover.property.time_zone
    starts = turnover.starts_at.in_time_zone(zone)
    ends = turnover.ends_at.in_time_zone(zone)
    if starts.to_date == ends.to_date
      "#{starts.strftime('%-l:%M %p')} – #{ends.strftime('%-l:%M %p')}"
    else
      "#{starts.strftime('%-l:%M %p')} – #{ends.strftime('%a %b %-d, %-l:%M %p')}"
    end
  end

  def day_label(date)
    if date == Date.current then "Today"
    elsif date == Date.current + 1 then "Tomorrow"
    else date.strftime("%a %b %-d")
    end
  end

  def time_ago_or_never(time)
    time ? "#{time_ago_in_words(time)} ago" : "never"
  end
end
