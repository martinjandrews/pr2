class MergeDuplicatePlayerCandidates2 < ActiveRecord::Migration[7.2]
  class Player < ActiveRecord::Base
    has_many :placings

    def merge_into(other)
      placings.each do |placing|
        next if Placing.exists?(edition: placing.edition, player: other)
        placing.update!(player: other)
      end
      destroy
    end
  end
  class Placing < ActiveRecord::Base
    belongs_to :edition
    belongs_to :player
  end

  # Source: automated name-similarity scan of the live `players` table (same-last-name
  # nickname/case/spelling matches, and same-first-name last-name spelling matches),
  # run after the Gippy Cup / Mt Isa / Big Guns / AEBF Singles & Plate / Ready's Xmas
  # Cup 2026 imports. Not verified against DOB, club, or tournament-draw adjacency --
  # review before running.
  #
  # Many groups are the *same* duplicate pattern as 20260726130000, re-created because
  # each tournament scrape does a fresh find_or_create_by! on (first_name, last_name):
  # merging historical rows doesn't stop a later import from spelling the name
  # differently again. Flagged "(recurring)" below. Consider adding these spellings to
  # aliases.csv so the scraper normalizes them before player creation next time.
  #
  # Confidence tiers, as in the prior migration: Very likely / Likely / Worth a look.
  #
  # Groups are identified by name rather than id, since player ids differ between
  # environments (e.g. production vs development).
  #
  # Candidates considered and REJECTED as likely different people (not merged; left
  # here for visibility since this was a full-table scan):
  #   Jonathan Charles / Nathan Charles, Ryan Smidt / Brian Smidt, Brandy Sharp /
  #   Branden Sharp, Dale Kennedy / Jaie Kennedy, Barry Scarborough / Gary
  #   Scarborough, Darron Wallace / Jarrod Wallace, David S / Gavin S, Tony B / Sonya
  #   B (surname is just a single letter -- likely incomplete records), Michael Jones
  #   / Michael Boes / Michael Bates / Mick Boes (cross-surname noise once the direct
  #   Michael Boes <-> Mick Boes pair is excluded), Dan Dickson / Dan Dirkson / Dan
  #   Derksen (three plausible but different surnames), Glen Carter / Glen Warner,
  #   Andy Bailey / Andy Miles / Andrew Riley, Andrew Paton / Andrew Heaton, James
  #   Menz / Jim Rene, Richard Damon / Richard Lamont, Scott Easton / Scott(y)
  #   Denston, Joe Ford / Joe Bird, Nathan Soder / Nathan Sopeer, Brett King / Brett
  #   Ringo, Chris Baker / Christian Booker, Alex Pace / Alex Hale, Alex Brooks / Alex
  #   Crook, Sam Lilly / Sam Hill, Darren Harris / Darren Morris, Rod Laube / Rod
  #   Lambi, Joshua Hogg / Joshua Hogan (Hogg and Hogan are each merged with their own
  #   nickname only, not with each other).
  def up
    ActiveRecord::Base.transaction do
      # --- Very likely: case-only or identical-spelling nickname, same exact surname ---

      # -> Matthew Gartrell  <-  Matt Gartrell
      merge_all(['Matt Gartrell'], into: 'Matthew Gartrell')

      # -> Cameron Dixon  <-  Cam Dixon
      merge_all(['Cam Dixon'], into: 'Cameron Dixon')

      # -> Robert Sugden  <-  Rob Sugden
      merge_all(['Rob Sugden'], into: 'Robert Sugden')

      # -> Jamie Buettner  <-  James Buettner
      merge_all(['James Buettner'], into: 'Jamie Buettner')

      # -> Ashley James  <-  Ash James
      merge_all(['Ash James'], into: 'Ashley James')

      # -> Eddie Edlinger  <-  Edward Edlinger
      merge_all(['Edward Edlinger'], into: 'Eddie Edlinger')

      # -> Chris Lilly  <-  Christopher Lilly
      merge_all(['Christopher Lilly'], into: 'Chris Lilly')

      # -> Brandon Gray  <-  Brandan Gray
      merge_all(['Brandan Gray'], into: 'Brandon Gray')

      # -> Dan Porter  <-  Danyal Porter
      merge_all(['Danyal Porter'], into: 'Dan Porter')

      # -> Kelvin Lee  <-  Kelvine Lee
      merge_all(['Kelvine Lee'], into: 'Kelvin Lee')

      # -> David Brown  <-  Dave Brown
      merge_all(['Dave Brown'], into: 'David Brown')

      # -> Matthew Wicks  <-  Matt Wicks
      merge_all(['Matt Wicks'], into: 'Matthew Wicks')

      # -> Matt Dunlop  <-  Matthew Dunlop
      merge_all(['Matthew Dunlop'], into: 'Matt Dunlop')

      # -> Sam Taylor  <-  Samuel Taylor
      merge_all(['Samuel Taylor'], into: 'Sam Taylor')

      # -> Mathew Franceschini  <-  Mat Franceschini, Matthew Franceschini
      merge_all(['Mat Franceschini', 'Matthew Franceschini'], into: 'Mathew Franceschini')

      # -> Daniel Dickson  <-  Dan Dickson
      merge_all(['Dan Dickson'], into: 'Daniel Dickson')

      # -> Kerrie Mengede  <-  Kerry Mengede
      merge_all(['Kerry Mengede'], into: 'Kerrie Mengede')

      # -> Ashley Pilgrim  <-  Ash Pilgram, Ash Pilgrim
      merge_all(['Ash Pilgram', 'Ash Pilgrim'], into: 'Ashley Pilgrim')

      # -> Steven Curtis  <-  Steve Curtis
      # Tied 1 placing each; fuller name kept arbitrarily.
      merge_all(['Steve Curtis'], into: 'Steven Curtis')

      # -> Robert Easter  <-  Rob Easter
      # Tied 1 placing each; fuller name kept arbitrarily.
      merge_all(['Rob Easter'], into: 'Robert Easter')

      # -> Seb Lehtonen  <-  Sebastian Lehtonen
      merge_all(['Sebastian Lehtonen'], into: 'Seb Lehtonen')

      # -> Scotty Denston  <-  Scott Denston
      merge_all(['Scott Denston'], into: 'Scotty Denston')

      # -> Mickey McCalden  <-  Micky McCalden, Micky Mccalden
      # Tied 1 placing each; this casing/spelling kept arbitrarily.
      merge_all(['Micky McCalden', 'Micky Mccalden'], into: 'Mickey McCalden')

      # -> Bassam Ali  <-  Basam Ali
      # Tied 1 placing each; fuller spelling kept arbitrarily.
      merge_all(['Basam Ali'], into: 'Bassam Ali')

      # -> Travis O'Mahony  <-  Travis Mahony
      # Same surname, missing the O' prefix.
      merge_all(['Travis Mahony'], into: "Travis O'Mahony")

      # -> Colin Laoutaris  <-  Colin Loautaris
      # Transposed letters.
      merge_all(['Colin Loautaris'], into: 'Colin Laoutaris')

      # -> Daniel Podgorski  <-  Daniel Pogorski
      # Dropped letter.
      merge_all(['Daniel Pogorski'], into: 'Daniel Podgorski')

      # -> Joshua Hogg  <-  Josh Hogg
      merge_all(['Josh Hogg'], into: 'Joshua Hogg')

      # -> Mark McDonagh  <-  Mark McDonaugh
      # Added letter.
      merge_all(['Mark McDonaugh'], into: 'Mark McDonagh')

      # -> Chris Asteriou  <-  Chris Ateriou
      # Dropped letter.
      merge_all(['Chris Ateriou'], into: 'Chris Asteriou')

      # -> Shannon Hinchcliffe  <-  Shannon Hinchcliff
      # Tied 1 placing each; fuller spelling kept arbitrarily.
      merge_all(['Shannon Hinchcliff'], into: 'Shannon Hinchcliffe')

      # -> Jeremy Giannini  <-  Jeremy Gianinni
      # Transposed letters.
      merge_all(['Jeremy Gianinni'], into: 'Jeremy Giannini')

      # -> Joy Sullivan  <-  Joy Sulliavan
      # Transposed letters.
      merge_all(['Joy Sulliavan'], into: 'Joy Sullivan')

      # --- Likely: nickname/short-full or spelling variant, moderate placing-count evidence ---

      # -> Christopher Davis / Chris Davis: kept the name with far more history.
      # -> Chris Davis  <-  Christopher Davis
      merge_all(['Christopher Davis'], into: 'Chris Davis')

      # -> Steve Halliday  <-  Steven Halliday
      merge_all(['Steven Halliday'], into: 'Steve Halliday')

      # -> Patrick Cowen  <-  Patrick Cowan
      # Tied 1 placing each; this spelling kept arbitrarily.
      merge_all(['Patrick Cowan'], into: 'Patrick Cowen')

      # -> Ron Callender  <-  Ron Callander
      # Note: 20260726130000's "Group 65" comment says the opposite direction
      # (Callander survives, Callender merged), but its code actually merged the
      # other way, so Callender is the one still alive. Keeping that as-is here
      # rather than re-flipping established history.
      merge_all(['Ron Callander'], into: 'Ron Callender')

      # --- Worth a look: plausible but less certain; verify before trusting ---

      # -> David Collingridge  <-  Dave Collingridge
      # Note: Dave Collingridge actually has more placings now (5 vs 4), but David
      # Collingridge is the already-established survivor from 20260726130000 --
      # kept for identity continuity rather than re-flipping on a single new
      # import's spelling.
      merge_all(['Dave Collingridge'], into: 'David Collingridge')

      # -> Josh Johnstone  <-  Joshua Johnstone, Joshua Johnston
      # The second merge assumes "Johnston"/"Johnstone" are the same surname typo'd.
      merge_all(['Joshua Johnstone', 'Joshua Johnston'], into: 'Josh Johnstone')

      # --- Recurring: same duplicate pattern as 20260726130000, re-created by a later import ---

      # -> Nicholas Edlinger  <-  Nic Edlinger
      merge_all(['Nic Edlinger'], into: 'Nicholas Edlinger')

      # -> Matthew Goodlock  <-  Matt Goodlock
      merge_all(['Matt Goodlock'], into: 'Matthew Goodlock')

      # -> Michael Girvan  <-  Mick Girvan
      merge_all(['Mick Girvan'], into: 'Michael Girvan')

      # -> Brendon D'Aquino  <-  Brendan D'Aquino
      merge_all(["Brendan D'Aquino"], into: "Brendon D'Aquino")

      # -> Bradley Oakman  <-  Brad Oakman
      merge_all(['Brad Oakman'], into: 'Bradley Oakman')

      # -> Aidan Stafford  <-  Aiden Stafford
      merge_all(['Aiden Stafford'], into: 'Aidan Stafford')

      # -> Scott McKay  <-  Scott Mckay
      merge_all(['Scott Mckay'], into: 'Scott McKay')

      # -> Brody Conroy  <-  Brodie Conroy
      merge_all(['Brodie Conroy'], into: 'Brody Conroy')

      # -> Joshua Hart  <-  Josh Hart
      merge_all(['Josh Hart'], into: 'Joshua Hart')

      # -> David Jaensch  <-  Dave Jaensch
      merge_all(['Dave Jaensch'], into: 'David Jaensch')

      # -> Christopher Sutton  <-  Chris Sutton
      merge_all(['Chris Sutton'], into: 'Christopher Sutton')

      # -> Michael Boes  <-  Mick Boes
      merge_all(['Mick Boes'], into: 'Michael Boes')

      # -> Christopher Sourris  <-  Chris Sourris
      merge_all(['Chris Sourris'], into: 'Christopher Sourris')

      # -> Joshua Hands  <-  Josh Hands
      merge_all(['Josh Hands'], into: 'Joshua Hands')

      # -> Len Stein  <-  Lenny Stein
      merge_all(['Lenny Stein'], into: 'Len Stein')

      # -> Adam Farrell  <-  ADAM FARRELL
      merge_all(['ADAM FARRELL'], into: 'Adam Farrell')

      # -> Bradley Joyes  <-  Brad Joyes
      merge_all(['Brad Joyes'], into: 'Bradley Joyes')

      # -> Samuel Burnett  <-  Sam Burnett
      merge_all(['Sam Burnett'], into: 'Samuel Burnett')

      # -> Thomas O'Keefe  <-  Thomas O'Keeffe, Tom O'Keefe
      merge_all(["Thomas O'Keeffe", "Tom O'Keefe"], into: "Thomas O'Keefe")
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def find_player(name)
    first, *rest = name.split(' ')
    Player.find_by!(first_name: first, last_name: rest.join(' '))
  end

  def merge_all(other_names, into:)
    survivor = find_player(into)
    other_names.each do |name|
      find_player(name).merge_into(survivor)
    end
  end
end
