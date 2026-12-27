require 'test_helper'

module Api
  module V1
    class PlayersControllerTest < ActionDispatch::IntegrationTest
      test "index includes each player's rating" do
        get api_v1_players_url
        assert_response :success

        body = JSON.parse(response.body)
        alice = body.find { |entry| entry["id"] == players(:alice).id }
        assert_equal 1612.5, alice["rating"]
        assert_equal 48.25, alice["rating_deviation"]
        assert_equal 37, alice["games_played"]
      end

      test "index returns null ratings for unrated players" do
        get api_v1_players_url
        assert_response :success

        body = JSON.parse(response.body)
        bob = body.find { |entry| entry["id"] == players(:bob).id }
        assert_nil bob["rating"]
        assert_nil bob["rating_deviation"]
        assert_equal 0, bob["games_played"]
      end

      test "show includes the player's rating" do
        get api_v1_player_url(players(:alice))
        assert_response :success

        body = JSON.parse(response.body)
        assert_equal 1612.5, body["rating"]
        assert_equal 48.25, body["rating_deviation"]
        assert_equal 37, body["games_played"]
        assert body.key?("placings")
      end

      test "show returns null ratings for an unrated player" do
        get api_v1_player_url(players(:bob))
        assert_response :success

        body = JSON.parse(response.body)
        assert_nil body["rating"]
        assert_nil body["rating_deviation"]
        assert_equal 0, body["games_played"]
      end
    end
  end
end
