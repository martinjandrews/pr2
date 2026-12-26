class Player < ApplicationRecord
  has_many :placings

  validates :first_name, :last_name, presence: true
  validates :rating, numericality: true, allow_nil: true
  validates :rating_deviation, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :games_played, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def name
    "#{first_name} #{last_name}"
  end

  def merge_into(other)
    placings.each do |placing|
      next if Placing.exists?(edition: placing.edition, player: other)
      placing.update!(player: other)
    end
    destroy
  end
end
