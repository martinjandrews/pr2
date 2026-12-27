class AddRatingAttributesToPlayers < ActiveRecord::Migration[7.2]
  def change
    add_column :players, :rating, :float
    add_column :players, :rating_deviation, :float
    add_column :players, :games_played, :integer, null: false, default: 0
  end
end
