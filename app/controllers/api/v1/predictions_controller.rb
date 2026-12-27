module Api
  module V1
    class PredictionsController < BaseController
      MAX_RACE_TO = 100

      # GET /api/v1/predictions?player_a=ID&player_b=ID[&race_to=N]
      def show
        player_a = Player.find_by(id: params[:player_a])
        player_b = Player.find_by(id: params[:player_b])
        return render_error(:not_found, "player_a not found") unless player_a
        return render_error(:not_found, "player_b not found") unless player_b
        return render_error(:unprocessable_entity, "player_a and player_b must be different players") if player_a == player_b

        unrated = [player_a, player_b].select { |player| player.rating.nil? }
        if unrated.any?
          return render_error(:unprocessable_entity, "#{unrated.map(&:name).to_sentence} #{unrated.one? ? 'has' : 'have'} no rating")
        end

        race_to = parse_race_to(params[:race_to])
        return render_error(:bad_request, "race_to must be a whole number from 1 to #{MAX_RACE_TO}") if race_to == :invalid

        prediction = Prediction.new(player_a, player_b)
        frame_a = prediction.frame_win_probability
        result = {
          player_a: player_json(player_a),
          player_b: player_json(player_b),
          frame: { player_a_win_probability: frame_a, player_b_win_probability: 1.0 - frame_a }
        }
        if race_to
          match_a = prediction.match_win_probability(race_to)
          result[:match] = {
            race_to: race_to,
            player_a_win_probability: match_a,
            player_b_win_probability: 1.0 - match_a
          }
        end

        render json: result
      end

      private

      def player_json(player)
        {
          id: player.id,
          name: player.name,
          rating: player.rating,
          rating_deviation: player.rating_deviation
        }
      end

      def parse_race_to(value)
        return nil if value.blank?

        race_to = Integer(value, 10, exception: false)
        race_to && race_to.between?(1, MAX_RACE_TO) ? race_to : :invalid
      end

      def render_error(status, message)
        render json: { error: message }, status: status
      end
    end
  end
end
