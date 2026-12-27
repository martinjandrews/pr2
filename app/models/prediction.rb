# Predicts frame and match outcomes between two rated players.
#
# Ratings come from the Bradley-Terry fit in lib/bradley_terry.rb, where a
# 100-point gap means 2:1 odds of winning a frame:
#
#   P(A wins a frame) = 1 / (1 + 2^(-(rating_A - rating_B) / 100))
#
# The formula is repeated here rather than required from lib/, because that
# solver needs the optional numo gems that the web app does not load.
class Prediction
  POINTS_PER_DOUBLING = 100.0

  attr_reader :player_a, :player_b

  def initialize(player_a, player_b)
    raise ArgumentError, "both players must be rated" if player_a.rating.nil? || player_b.rating.nil?

    @player_a = player_a
    @player_b = player_b
  end

  # Probability that player_a wins a single frame.
  def frame_win_probability
    @frame_win_probability ||=
      1.0 / (1.0 + 2.0**(-(player_a.rating - player_b.rating) / POINTS_PER_DOUBLING))
  end

  # Probability that player_a wins a race to race_to frames, treating each
  # frame as independent with the same frame_win_probability.
  #
  # A wins race_to-k when B has taken k < race_to frames by the time A takes
  # the last one: C(race_to - 1 + k, k) orderings of the earlier frames, each
  # with probability p^race_to * q^k.
  def match_win_probability(race_to)
    p = frame_win_probability
    q = 1.0 - p
    (0...race_to).sum do |k|
      binomial(race_to - 1 + k, k) * p**race_to * q**k
    end
  end

  private

  def binomial(n, k)
    (1..k).reduce(1) { |acc, i| acc * (n - k + i) / i }
  end
end
