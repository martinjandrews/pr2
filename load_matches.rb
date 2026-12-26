#!/usr/bin/env ruby
# Usage: ruby load_matches.rb matches.csv [matches2.csv ...] [--save ratings.json] [--fast] [--minimum-race N]
# --fast skips uncertainty (+/-) calculation, much quicker for large datasets
# --minimum-race N only includes files whose first match has a winning score >= N

require 'csv'
require_relative 'lib/rating_engine'

save_path    = ARGV[ARGV.index('--save') + 1] if ARGV.include?('--save')
fast_mode    = ARGV.include?('--fast')
min_race     = ARGV.include?('--minimum-race') ? ARGV[ARGV.index('--minimum-race') + 1].to_i : nil
csv_paths    = ARGV.each_with_index
                   .reject { |a, _| a.start_with?('--') }
                   .reject { |_, i| i > 0 && (ARGV[i - 1] == '--save' || ARGV[i - 1] == '--minimum-race') }
                   .map(&:first)

abort "Usage: ruby load_matches.rb matches.csv [--save ratings.json] [--minimum-race N]" if csv_paths.empty?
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

# Load alias map (alias → canonical) from aliases.csv if present.
# Add rows to that file to merge players whose names vary across competitions.
aliases_path = File.join(__dir__, 'aliases.csv')
alias_map = {}
if File.exist?(aliases_path)
  CSV.foreach(aliases_path, headers: true) do |row|
    canonical = row['canonical']&.strip
    aliased   = row['alias']&.strip
    alias_map[aliased] = canonical if canonical && aliased
  end
  puts "Loaded #{alias_map.size} player aliases" unless alias_map.empty?
end

def resolve(name, alias_map)
  alias_map[name] || name
end

rows_loaded = 0
skipped     = 0

csv_paths.each do |csv_path|
  CSV.foreach(csv_path, headers: true) do |row|
    player_a = resolve(row['player_a']&.strip, alias_map)
    player_b = resolve(row['player_b']&.strip, alias_map)
    score_a  = row['score_a']&.strip&.to_i
    score_b  = row['score_b']&.strip&.to_i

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

    engine.record_match(a_id, b_id, frames)
    rows_loaded += 1
  end
end

abort "No valid match rows found in #{csv_paths.join(', ')}" if rows_loaded == 0

engine.recompute_ratings(compute_uncertainty: !fast_mode)

puts "=== Ratings (#{rows_loaded} matches, #{engine.players.size} players) ==="
engine.print_ratings

if save_path
  engine.save(save_path)
  puts "\nSaved to #{save_path}"
end
