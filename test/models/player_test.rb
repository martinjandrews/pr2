require 'test_helper'

class PlayerTest < ActiveSupport::TestCase
  test "valid with first and last name" do
    assert players(:alice).valid?
  end

  test "invalid without first name" do
    refute Player.new(last_name: "Smith").valid?
  end

  test "invalid without last name" do
    refute Player.new(first_name: "Alice").valid?
  end

  test "name returns full name" do
    assert_equal "Alice Smith", players(:alice).name
  end

  test "new players start unrated with no games" do
    player = Player.create!(first_name: "New", last_name: "Player")
    assert_nil player.rating
    assert_nil player.rating_deviation
    assert_equal 0, player.games_played
  end

  test "valid with rating attributes" do
    player = players(:alice)
    player.assign_attributes(rating: 612.4, rating_deviation: 18.2, games_played: 240)
    assert player.valid?
  end

  test "invalid with negative rating deviation" do
    player = players(:alice)
    player.rating_deviation = -1
    refute player.valid?
  end

  test "invalid with negative or fractional games played" do
    player = players(:alice)
    player.games_played = -1
    refute player.valid?
    player.games_played = 1.5
    refute player.valid?
  end
end
