#!/usr/bin/env ruby
# Usage: ruby load_matches.rb matches.csv [matches2.csv ...] [--save ratings.json] [--csv ratings.csv] [--fast] [--minimum-race N] [--half-life DAYS | --no-decay]
# --csv PATH writes each player's name, rating, +/- and games to a CSV file
# --fast skips uncertainty (+/-) calculation
# --minimum-race N only includes files whose first match has a winning score >= N
# --half-life DAYS weights matches by age: one DAYS older than the latest match
#   counts half as much, one 2*DAYS older a quarter, and so on (default 730, i.e. 2 years)
# --no-decay counts every match equally, however old

require 'bundler/setup'
require 'csv'
require_relative 'lib/rating_engine'
require_relative 'lib/aliases'

save_path    = ARGV[ARGV.index('--save') + 1] if ARGV.include?('--save')
csv_out_path = ARGV[ARGV.index('--csv') + 1] if ARGV.include?('--csv')
fast_mode    = ARGV.include?('--fast')
min_race     = ARGV.include?('--minimum-race') ? ARGV[ARGV.index('--minimum-race') + 1].to_i : nil
DEFAULT_HALF_LIFE_DAYS = 730.0 # 2 years

no_decay     = ARGV.include?('--no-decay')
half_life    = if ARGV.include?('--half-life')
                 Float(ARGV[ARGV.index('--half-life') + 1], exception: false)
               elsif !no_decay
                 DEFAULT_HALF_LIFE_DAYS
               end
csv_paths    = ARGV.each_with_index
                   .reject { |a, _| a.start_with?('--') }
                   .reject { |_, i| i > 0 && %w[--save --csv --minimum-race --half-life].include?(ARGV[i - 1]) }
                   .map(&:first)

abort "Usage: ruby load_matches.rb matches.csv [--save ratings.json] [--csv ratings.csv] [--minimum-race N] [--half-life DAYS | --no-decay]" if csv_paths.empty?
abort "Use either --half-life or --no-decay, not both" if no_decay && ARGV.include?('--half-life')
abort "--half-life needs a positive number of days" if ARGV.include?('--half-life') && !half_life&.positive?
csv_paths.each { |p| abort "File not found: #{p}" unless File.exist?(p) }

if min_race
  original_count = csv_paths.size
  csv_paths = csv_paths.select do |path|
    first_row = CSV.foreach(path, headers: true).first
    next false unless first_row
    score_a = first_row['score_a']&.strip&.to_i
    score_b = first_row['score_b']&.strip&.to_i
    next false unless score_a && score_b
    winning_score = [score_a, score_b].max
    winning_score >= min_race
  end
  excluded = original_count - csv_paths.size
  puts "minimum-race #{min_race}: excluded #{excluded} file(s), kept #{csv_paths.size}" if excluded > 0
  abort "No files passed the --minimum-race #{min_race} filter" if csv_paths.empty?
end

engine     = RatingEngine.new(baseline: 500.0)
player_ids = {}  # name -> id

# Load aliases (alias → canonical) from aliases.csv if present. Rows with an
# event apply only to that event's file (see lib/aliases.rb).
aliases = Aliases.load(File.join(__dir__, 'aliases.csv'))
unless aliases.empty?
  detail = aliases.event_count.positive? ? " (#{aliases.event_count} for single events)" : ''
  puts "Loaded #{aliases.size} player aliases#{detail}"
end

rows_loaded = 0
skipped     = 0

csv_paths.each do |csv_path|
  event = File.basename(csv_path, '.csv')
  CSV.foreach(csv_path, headers: true) do |row|
    player_a = aliases.resolve(row['player_a']&.strip, event)
    player_b = aliases.resolve(row['player_b']&.strip, event)
    score_a  = row['score_a']&.strip&.to_i
    score_b  = row['score_b']&.strip&.to_i
    played_on = begin
      Date.iso8601(row['date'].to_s.strip)
    rescue Date::Error
      nil
    end

    unless player_a && player_b && row['score_a'] && row['score_b']
      warn "Skipping incomplete row: #{row.to_h}"
      skipped += 1
      next
    end

    if player_a == player_b
      warn "Skipping row where both players are the same: #{player_a}"
      skipped += 1
      next
    end

    if score_a < 0 || score_b < 0 || (score_a + score_b) == 0
      warn "Skipping row with invalid scores: #{score_a}-#{score_b}"
      skipped += 1
      next
    end

    [player_a, player_b].each do |full_name|
      player_ids[full_name] ||= engine.add_player(*full_name.split(' ', 2))
    end

    a_id   = player_ids[player_a]
    b_id   = player_ids[player_b]
    frames = [a_id] * score_a + [b_id] * score_b

    engine.record_match(a_id, b_id, frames, played_on: played_on)
    rows_loaded += 1
  end
end

abort "No valid match rows found in #{csv_paths.join(', ')}" if rows_loaded == 0

begin
  engine.recompute_ratings(compute_uncertainty: !fast_mode, half_life_days: half_life)
rescue ArgumentError => e
  abort e.message
end

if half_life
  latest = engine.matches.map(&:played_on).max
  puts "Time decay: half-life #{half_life.round(1)} days, measured back from #{latest.iso8601}"
else
  puts "Time decay: off (--no-decay)"
end

puts "=== Ratings (#{rows_loaded} matches, #{engine.players.size} players) ==="
engine.print_ratings

if save_path
  engine.save(save_path)
  puts "\nSaved to #{save_path}"
end

if csv_out_path
  CSV.open(csv_out_path, 'w') do |csv|
    csv << %w[name rating rating_deviation games_played]
    engine.leaderboard.each do |p|
      deviation = p.rating_deviation.nan? ? nil : p.rating_deviation.round(1) if p.rating_deviation
      csv << [p.name, p.rating.round(1), deviation, p.games_played]
    end
  end
  puts "\nWrote ratings to #{csv_out_path}"
end
