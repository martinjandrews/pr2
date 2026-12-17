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

      # -> Matthew Gartrell (#30)  <-  Matt Gartrell (#1746)
      merge_all([1746], into: 30)

      # -> Cameron Dixon (#252)  <-  Cam Dixon (#1685)
      merge_all([1685], into: 252)

      # -> Robert Sugden (#124)  <-  Rob Sugden (#473)
      merge_all([473], into: 124)

      # -> Jamie Buettner (#126)  <-  James Buettner (#1805)
      merge_all([1805], into: 126)

      # -> Ashley James (#130)  <-  Ash James (#1578)
      merge_all([1578], into: 130)

      # -> Eddie Edlinger (#132)  <-  Edward Edlinger (#316)
      merge_all([316], into: 132)

      # -> Chris Lilly (#236)  <-  Christopher Lilly (#1776)
      merge_all([1776], into: 236)

      # -> Brandon Gray (#1758)  <-  Brandan Gray (#1933)
      merge_all([1933], into: 1758)

      # -> Dan Porter (#1719)  <-  Danyal Porter (#369)
      merge_all([369], into: 1719)

      # -> Kelvin Lee (#1625)  <-  Kelvine Lee (#1225)
      merge_all([1225], into: 1625)

      # -> David Brown (#994)  <-  Dave Brown (#1107)
      merge_all([1107], into: 994)

      # -> Matthew Wicks (#1285)  <-  Matt Wicks (#1817)
      merge_all([1817], into: 1285)

      # -> Matt Dunlop (#1761)  <-  Matthew Dunlop (#1713)
      merge_all([1713], into: 1761)

      # -> Sam Taylor (#514)  <-  Samuel Taylor (#1911)
      merge_all([1911], into: 514)

      # -> Mathew Franceschini (#538)  <-  Mat Franceschini (#1720), Matthew Franceschini (#1902)
      merge_all([1720, 1902], into: 538)

      # -> Daniel Dickson (#901)  <-  Dan Dickson (#1121)
      merge_all([1121], into: 901)

      # -> Aaron Hall (#902)  <-  AARON HALL (#1083)
      merge_all([1083], into: 902)

      # -> Kerrie Mengede (#1060)  <-  Kerry Mengede (#1113)
      merge_all([1113], into: 1060)

      # -> Ashley Pilgrim (#1126)  <-  Ash Pilgrim (#1070), Ash Pilgrim (#1592)
      merge_all([1070, 1592], into: 1126)

      # -> Steven Curtis (#1144)  <-  Steve Curtis (#1495)
      # Tied 1 placing each; fuller name kept arbitrarily.
      merge_all([1495], into: 1144)

      # -> Robert Easter (#1323)  <-  Rob Easter (#1350)
      # Tied 1 placing each; fuller name kept arbitrarily.
      merge_all([1350], into: 1323)

      # -> Seb Lehtonen (#1324)  <-  Sebastian Lehtonen (#1917)
      merge_all([1917], into: 1324)

      # -> Scotty Denston (#1754)  <-  Scott Denston (#1594)
      merge_all([1594], into: 1754)

      # -> Mickey McCalden (#1831)  <-  Micky McCalden (#1680), Micky Mccalden (#1941)
      # Tied 1 placing each; this casing/spelling kept arbitrarily.
      merge_all([1680, 1941], into: 1831)

      # -> Bassam Ali (#1812)  <-  Basam Ali (#1747)
      # Tied 1 placing each; fuller spelling kept arbitrarily.
      merge_all([1747], into: 1812)

      # -> Travis O'Mahony (#31)  <-  Travis Mahony (#743)
      # Same surname, missing the O' prefix.
      merge_all([743], into: 31)

      # -> Colin Laoutaris (#1231)  <-  Colin Loautaris (#1673)
      # Transposed letters.
      merge_all([1673], into: 1231)

      # -> Daniel Podgorski (#515)  <-  Daniel Pogorski (#1721)
      # Dropped letter.
      merge_all([1721], into: 515)

      # -> Joshua Hogg (#1092)  <-  Josh Hogg (#1767)
      merge_all([1767], into: 1092)

      # -> Mark McDonagh (#1003)  <-  Mark McDonaugh (#1842)
      # Added letter.
      merge_all([1842], into: 1003)

      # -> Chris Asteriou (#1647)  <-  Chris Ateriou (#1630)
      # Dropped letter.
      merge_all([1630], into: 1647)

      # -> Shannon Hinchcliffe (#1807)  <-  Shannon Hinchcliff (#1168)
      # Tied 1 placing each; fuller spelling kept arbitrarily.
      merge_all([1168], into: 1807)

      # -> Jeremy Giannini (#1757)  <-  Jeremy Gianinni (#1932)
      # Transposed letters.
      merge_all([1932], into: 1757)

      # -> Joy Sullivan (#693)  <-  Joy Sulliavan (#1629)
      # Transposed letters.
      merge_all([1629], into: 693)

      # --- Likely: nickname/short-full or spelling variant, moderate placing-count evidence ---

      # -> Christopher Davis / Chris Davis: kept the name with far more history.
      # -> Chris Davis (#501)  <-  Christopher Davis (#458)
      merge_all([458], into: 501)

      # -> Steve Halliday (#50)  <-  Steven Halliday (#1179)
      merge_all([1179], into: 50)

      # -> Patrick Cowen (#561)  <-  Patrick Cowan (#1930)
      # Tied 1 placing each; this spelling kept arbitrarily.
      merge_all([1930], into: 561)

      # -> Ron Callender (#882)  <-  Ron Callander (#1878)
      # Note: 20260726130000's "Group 65" comment says the opposite direction
      # (Callander survives, Callender merged), but its code actually ran
      # merge_all([1185], into: 882), so Callender (#882) is the one still alive.
      # Keeping that as-is here rather than re-flipping established history.
      merge_all([1878], into: 882)

      # --- Worth a look: plausible but less certain; verify before trusting ---

      # -> David Collingridge (#1245)  <-  Dave Collingridge (#1785)
      # Note: Dave Collingridge (#1785) actually has more placings now (5 vs 4), but
      # #1245 is the already-established survivor from 20260726130000 -- kept for
      # identity continuity rather than re-flipping on a single new import's spelling.
      merge_all([1785], into: 1245)

      # -> Josh Johnstone (#428)  <-  Joshua Johnstone (#1786), Joshua Johnston (#1869)
      # The second merge assumes "Johnston"/"Johnstone" are the same surname typo'd.
      merge_all([1786, 1869], into: 428)

      # --- Recurring: same duplicate pattern as 20260726130000, re-created by a later import ---

      # -> Nicholas Edlinger (#136)  <-  Nic Edlinger (#1820)
      merge_all([1820], into: 136)

      # -> Matthew Goodlock (#138)  <-  Matt Goodlock (#1921)
      merge_all([1921], into: 138)

      # -> Michael Girvan (#171)  <-  Mick Girvan (#1903)
      merge_all([1903], into: 171)

      # -> Brendon D'Aquino (#212)  <-  Brendan D'Aquino (#1910)
      merge_all([1910], into: 212)

      # -> Bradley Oakman (#293)  <-  Brad Oakman (#1923)
      merge_all([1923], into: 293)

      # -> Aidan Stafford (#401)  <-  Aiden Stafford (#1860)
      merge_all([1860], into: 401)

      # -> Scott McKay (#466)  <-  Scott Mckay (#1782)
      merge_all([1782], into: 466)

      # -> Brody Conroy (#487)  <-  Brodie Conroy (#1915)
      merge_all([1915], into: 487)

      # -> Joshua Hart (#539)  <-  Josh Hart (#1834)
      merge_all([1834], into: 539)

      # -> David Jaensch (#700)  <-  Dave Jaensch (#1940)
      merge_all([1940], into: 700)

      # -> Christopher Sutton (#656)  <-  Chris Sutton (#1723)
      merge_all([1723], into: 656)

      # -> Michael Boes (#666)  <-  Mick Boes (#1683)
      merge_all([1683], into: 666)

      # -> Christopher Sourris (#889)  <-  Chris Sourris (#1850)
      merge_all([1850], into: 889)

      # -> Joshua Hands (#894)  <-  Josh Hands (#1876)
      merge_all([1876], into: 894)

      # -> Len Stein (#910)  <-  Lenny Stein (#1839)
      merge_all([1839], into: 910)

      # -> Adam Farrell (#1512)  <-  ADAM FARRELL (#1855)
      merge_all([1855], into: 1512)

      # -> Bradley Joyes (#1386)  <-  Brad Joyes (#1844)
      merge_all([1844], into: 1386)

      # -> Samuel Burnett (#1609)  <-  Sam Burnett (#1736)
      merge_all([1736], into: 1609)

      # -> Thomas O'Keefe (#615)  <-  Thomas O'Keeffe (#1725), Tom O'Keefe (#1929)
      merge_all([1725, 1929], into: 615)
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def merge_all(other_ids, into:)
    survivor = Player.find(into)
    other_ids.each do |id|
      Player.find(id).merge_into(survivor)
    end
  end
end
