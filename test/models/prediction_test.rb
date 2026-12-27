require 'test_helper'

class PredictionTest < ActiveSupport::TestCase
  # Alice is rated exactly 100 points above Carol, which means 2:1 frame odds.
  setup do
    @prediction = Prediction.new(players(:alice), players(:carol))
  end

  test "a 100 point gap gives the stronger player 2:1 odds of a frame" do
    assert_in_delta 2.0 / 3, @prediction.frame_win_probability, 1e-12
  end

  test "the weaker player's chance is the complement" do
    reverse = Prediction.new(players(:carol), players(:alice))
    assert_in_delta 1.0 / 3, reverse.frame_win_probability, 1e-12
  end

  test "equal ratings give an even frame" do
    twin = Player.new(first_name: "Alice", last_name: "Twin", rating: players(:alice).rating)
    assert_in_delta 0.5, Prediction.new(players(:alice), twin).frame_win_probability, 1e-12
  end

  test "a race to 1 is a single frame" do
    assert_in_delta 2.0 / 3, @prediction.match_win_probability(1), 1e-12
  end

  test "longer races favour the stronger player more" do
    # Race to 2: p^2 (1 + 2q) = 20/27. Race to 3: p^3 (1 + 3q + 6q^2) = 64/81.
    assert_in_delta 20.0 / 27, @prediction.match_win_probability(2), 1e-12
    assert_in_delta 64.0 / 81, @prediction.match_win_probability(3), 1e-12
  end

  test "match probabilities for both players add to 1" do
    reverse = Prediction.new(players(:carol), players(:alice))
    assert_in_delta 1.0, @prediction.match_win_probability(9) + reverse.match_win_probability(9), 1e-12
  end

  test "an unrated player cannot be predicted" do
    assert_raises(ArgumentError) { Prediction.new(players(:alice), players(:bob)) }
  end
end
