# Batch maximum-likelihood (Bradley-Terry) rating solver.
#
# Model
# -----
# Each frame (not match) is one binary trial. For a frame between player i
# and player j where i is "player_a" and j is "player_b":
#
#   logit(P(i wins)) = theta_i - theta_j
#
# theta values live in natural log-odds units. We convert to/from a display
# rating scale where a 100-point gap means a 2:1 win probability, matching
# FargoRate's published behaviour:
#
#   P = 1 / (1 + 10^(-(R_i - R_j)/S)),   S = 100 / log10(2) ~= 332.19
#
# Fitting is done via Newton-Raphson (IRLS) with L2 ridge regularization.
# Matrix work uses Numo::NArray, with LAPACK (via numo-linalg-alt) for the
# linear solve and the inverse used for uncertainty.

begin
  require 'numo/narray'
  require 'numo/linalg'
rescue LoadError
  abort "The rating solver needs the numo-narray-alt and numo-linalg-alt gems.\n" \
        "Install them with: bundle config set --local with rating && bundle install\n" \
        "then run scripts with bundle exec."
end

module BradleyTerry
  SCALE_S = 100.0 / Math.log10(2.0)  # ~= 332.1928
  LN10    = Math.log(10.0)

  FitResult        = Struct.new(:ratings, :rating_deviation, :games_played)

  def self.rating_to_theta(rating, baseline, scale = SCALE_S)
    (rating - baseline) * LN10 / scale
  end

  def self.theta_to_rating(theta, baseline, scale = SCALE_S)
    baseline + theta * scale / LN10
  end

  def self.win_probability(rating_i, rating_j, scale = SCALE_S)
    1.0 / (1.0 + 10.0**(-(rating_i - rating_j) / scale))
  end

  # frame_rows: array of [player_a_id, player_b_id, winner_id] or
  # [player_a_id, player_b_id, winner_id, weight], one per frame. The weight
  # (default 1.0) scales how much the frame counts in the fit, e.g. for time
  # decay. games_played still counts every frame once.
  def self.fit_ratings(
    frame_rows,
    baseline: 500.0,
    scale: SCALE_S,
    ridge_lambda: 1.0,
    max_iter: 100,
    tol: 1e-8,
    compute_uncertainty: true
  )
    return FitResult.new({}, {}, {}) if frame_rows.empty?

    player_ids = frame_rows.flat_map { |row| [row[0], row[1]] }.uniq.sort
    idx_of     = player_ids.each_with_index.to_h
    n          = player_ids.size

    games_played = player_ids.each_with_object({}) { |pid, h| h[pid] = 0 }

    # Every frame between the same (a, b) pair has the same win probability,
    # so frames are grouped by pair: [weighted frames played, weighted frames a won].
    pair_counts = Hash.new { |h, k| h[k] = [0.0, 0.0] }
    frame_rows.each do |a_id, b_id, winner_id, weight|
      weight ||= 1.0
      counts = pair_counts[[idx_of[a_id], idx_of[b_id]]]
      counts[0] += weight
      counts[1] += weight if winner_id == a_id
      games_played[a_id] += 1
      games_played[b_id] += 1
    end

    pairs  = pair_counts.keys
    a_idx  = Numo::Int32.cast(pairs.map(&:first))
    b_idx  = Numo::Int32.cast(pairs.map(&:last))
    played = Numo::DFloat.cast(pair_counts.values.map(&:first))
    a_wins = Numo::DFloat.cast(pair_counts.values.map(&:last))

    # Flat (row * n + col) positions of each pair's four Hessian entries,
    # used to scatter-add the pair weights into the n x n matrix.
    diag_aa = a_idx * (n + 1)
    diag_bb = b_idx * (n + 1)
    off_ab  = a_idx * n + b_idx
    off_ba  = b_idx * n + a_idx
    diag    = Numo::Int32.new(n).seq * (n + 1)
    h_pos   = diag_aa.concatenate(diag_bb).concatenate(off_ab).concatenate(off_ba).concatenate(diag)

    # The Hessian is negative definite, so we work with its negation
    # (positive definite: a weighted graph Laplacian plus the ridge term) and
    # solve with a Cholesky factorization.
    ridge  = Numo::DFloat.new(n).fill(ridge_lambda)
    beta   = Numo::DFloat.zeros(n)
    neg_h  = nil

    max_iter.times do
      eta = beta[a_idx] - beta[b_idx]
      p_k = sigmoid(eta)
      w   = played * clamp_min(p_k * (1.0 - p_k), 1e-6)
      r   = a_wins - played * p_k

      grad = a_idx.bincount(r, minlength: n) - b_idx.bincount(r, minlength: n) - ridge * beta

      h_weights = w.concatenate(w).concatenate(-w).concatenate(-w).concatenate(ridge)
      neg_h     = h_pos.bincount(h_weights, minlength: n * n).reshape(n, n)

      begin
        step = Numo::Linalg.cho_solve(Numo::Linalg.cho_fact(neg_h), grad)
      rescue StandardError
        break
      end

      beta_new  = beta + step
      converged = (beta_new - beta).abs.max < tol
      beta      = beta_new
      break if converged
    end

    # Centre thetas so mean sits at 0 → ratings centred on baseline.
    thetas = (beta - beta.mean).to_a

    ratings = {}
    player_ids.each { |pid| ratings[pid] = theta_to_rating(thetas[idx_of[pid]], baseline, scale) }

    # Approximate per-player standard error from the diagonal of the inverse
    # of the negated Hessian (the covariance of the fitted thetas).
    rating_deviation = {}
    if compute_uncertainty
      begin
        cov_diag = Numo::Linalg.cho_inv(Numo::Linalg.cho_fact(neg_h)).diagonal.to_a
        player_ids.each do |pid|
          se_theta = Math.sqrt([cov_diag[idx_of[pid]], 0.0].max)
          rating_deviation[pid] = se_theta * scale / LN10
        end
      rescue StandardError
        player_ids.each { |pid| rating_deviation[pid] = Float::NAN }
      end
    end

    FitResult.new(ratings, rating_deviation, games_played)
  end

  # --- vector helpers ---

  def self.sigmoid(z)
    1.0 / (1.0 + Numo::NMath.exp(-z.clip(-500.0, 500.0)))
  end

  def self.clamp_min(v, min)
    v.clip(min, Float::INFINITY)
  end
end
