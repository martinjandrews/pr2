require 'csv'

# Saves the ratings snapshot results/player_ratings/2026-12-13.csv (written by
# load_matches.rb --csv, with matches up to 2026-12-13) onto players.
#
# Names are matched to existing players ignoring case and extra spaces. A rated
# name with no matching player gets a new Player record. Players not in the
# snapshot are reset to unrated.
class ImportPlayerRatings20261213 < ActiveRecord::Migration[7.2]
  RATINGS_FILE = 'results/player_ratings/2026-12-13.csv'

  class Player < ActiveRecord::Base
    has_many :placings
  end
  class Placing < ActiveRecord::Base; end

  def self.name_key(name)
    name.to_s.squish.downcase
  end

  def up
    Player.reset_column_information
    rows = CSV.read(RATINGS_FILE, headers: true)

    Player.update_all(rating: nil, rating_deviation: nil, games_played: 0)
    # Prefer a player whose name matches exactly, then one that differs only in
    # case or spacing (some databases hold both, e.g. "AARON HALL" and "Aaron Hall").
    all_players = Player.order(:id).to_a
    exact   = all_players.index_by { |p| "#{p.first_name} #{p.last_name}".squish }
    players = all_players.reverse.index_by { |p| self.class.name_key("#{p.first_name} #{p.last_name}") }

    updated = created = 0
    rows.each do |row|
      name = row['name'].to_s.squish
      next if name.empty?

      attributes = {
        rating:           Float(row['rating']),
        rating_deviation: row['rating_deviation'].to_s.empty? ? nil : Float(row['rating_deviation']),
        games_played:     Integer(row['games_played'])
      }

      player = exact[name] || players[self.class.name_key(name)]
      if player
        player.update!(attributes)
        updated += 1
      else
        first, last = name.split(' ', 2)
        player = Player.create!(attributes.merge(first_name: first, last_name: last.to_s))
        players[self.class.name_key(name)] = player
        created += 1
      end
    end

    puts "  #{updated} players updated, #{created} players created from #{RATINGS_FILE}"
  end

  def down
    Player.reset_column_information
    rows = CSV.read(RATINGS_FILE, headers: true)
    rated_names = rows.map { |row| self.class.name_key(row['name']) }.to_set

    # Players this migration created have no placings; every player that existed
    # before it came from a placings import.
    created = Player.where.not(id: Placing.select(:player_id))
                    .select { |p| rated_names.include?(self.class.name_key("#{p.first_name} #{p.last_name}")) }
    created.each(&:destroy!)

    Player.update_all(rating: nil, rating_deviation: nil, games_played: 0)
    puts "  #{created.size} players removed, ratings cleared"
  end
end
