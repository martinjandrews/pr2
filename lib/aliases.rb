require 'csv'

# Player name aliases from aliases.csv, with columns canonical,alias,event.
#
# A row with no event applies everywhere. A row with an event applies only to
# that event, named by its results file without .csv (e.g. gippy_cup_2026),
# and takes precedence over a global alias for the same name. Use an event
# alias when a name is misspelt in one event but belongs to a different real
# person elsewhere.
class Aliases
  def self.load(path)
    aliases = new
    return aliases unless File.exist?(path)

    CSV.foreach(path, headers: true) do |row|
      canonical = row['canonical']&.strip
      aliased   = row['alias']&.strip
      next if canonical.to_s.empty? || aliased.to_s.empty?

      event = row['event']&.strip
      aliases.add(aliased, canonical, event: event.to_s.empty? ? nil : event)
    end
    aliases
  end

  def initialize
    @global    = {}
    @per_event = Hash.new { |h, k| h[k] = {} }
  end

  def add(aliased, canonical, event: nil)
    (event ? @per_event[event] : @global)[aliased] = canonical
  end

  # The canonical name for name in event (or anywhere, if event is nil).
  def resolve(name, event = nil)
    return name if name.nil?

    (event && @per_event.fetch(event, nil)&.[](name)) || @global[name] || name
  end

  # Only the aliases for one event, ignoring global ones.
  def resolve_for_event(name, event)
    @per_event.fetch(event, nil)&.[](name) || name
  end

  def global_count
    @global.size
  end

  def event_count
    @per_event.values.sum(&:size)
  end

  def size
    global_count + event_count
  end

  def empty?
    size.zero?
  end
end
