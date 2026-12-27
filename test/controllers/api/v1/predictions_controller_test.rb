require 'test_helper'

module Api
  module V1
    class PredictionsControllerTest < ActionDispatch::IntegrationTest
      test "returns the frame win probability for each player" do
        get api_v1_predictions_url(player_a: players(:alice).id, player_b: players(:carol).id)
        assert_response :success

        body = JSON.parse(response.body)
        assert_equal players(:alice).id, body["player_a"]["id"]
        assert_equal "Alice Smith", body["player_a"]["name"]
        assert_equal 1612.5, body["player_a"]["rating"]
        assert_equal 48.25, body["player_a"]["rating_deviation"]
        assert_equal players(:carol).id, body["player_b"]["id"]
        assert_in_delta 2.0 / 3, body["frame"]["player_a_win_probability"], 1e-9
        assert_in_delta 1.0 / 3, body["frame"]["player_b_win_probability"], 1e-9
        assert_not body.key?("match")
      end

      test "includes the match win probability when race_to is given" do
        get api_v1_predictions_url(player_a: players(:alice).id, player_b: players(:carol).id, race_to: 3)
        assert_response :success

        match = JSON.parse(response.body)["match"]
        assert_equal 3, match["race_to"]
        assert_in_delta 64.0 / 81, match["player_a_win_probability"], 1e-9
        assert_in_delta 17.0 / 81, match["player_b_win_probability"], 1e-9
      end

      test "rejects an invalid race_to" do
        ["0", "-2", "abc", "2.5", "101"].each do |race_to|
          get api_v1_predictions_url(player_a: players(:alice).id, player_b: players(:carol).id, race_to: race_to)
          assert_response :bad_request, "race_to=#{race_to}"
          assert_match(/race_to/, JSON.parse(response.body)["error"])
        end
      end

      test "returns not found for an unknown player" do
        get api_v1_predictions_url(player_a: players(:alice).id, player_b: 0)
        assert_response :not_found
        assert_equal "player_b not found", JSON.parse(response.body)["error"]
      end

      test "returns not found when a player is missing" do
        get api_v1_predictions_url(player_b: players(:carol).id)
        assert_response :not_found
        assert_equal "player_a not found", JSON.parse(response.body)["error"]
      end

      test "rejects an unrated player" do
        get api_v1_predictions_url(player_a: players(:alice).id, player_b: players(:bob).id)
        assert_response :unprocessable_entity
        assert_equal "Bob Jones has no rating", JSON.parse(response.body)["error"]
      end

      test "rejects the same player on both sides" do
        get api_v1_predictions_url(player_a: players(:alice).id, player_b: players(:alice).id)
        assert_response :unprocessable_entity
      end
    end
  end
end
