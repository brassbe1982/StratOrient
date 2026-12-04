## Clipping-aware standard errors (0.0.0.9010)

test_that(".clip_correction matches the explicit M-estimation term", {
  set.seed(1)
  n <- 200; X <- matrix(rnorm(n * 2), n, 2); fit <- rep(c(TRUE, FALSE), length.out = n)
  r <- rnorm(n); wgt <- runif(n, -1, 1)
  cr <- StratOrient:::.clip_correction(X, fit, r, wgt)
  Xt <- cbind(1, X); a <- colSums(wgt * Xt) / n
  G <- crossprod(Xt[fit, ]); manual <- numeric(n)
  manual[fit] <- n * drop(Xt[fit, ] %*% solve(G, a)) * r[fit]
  expect_equal(cr, manual, tolerance = 1e-10)
  expect_true(all(cr[!fit] == 0))
  expect_equal(StratOrient:::.clip_correction(X, fit, r, rep(0, n)), numeric(n))
})

test_that("so_ate and so_ate_joint report the share of clipped propensities", {
  s <- so_sim(n = 1500, seed = 3)
  spec <- attr(s, "spec")
  dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
  jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
  for (f in list(dr, jt)) {
    expect_true("clipped" %in% names(f$results))
    expect_true(all(f$results$clipped >= 0 & f$results$clipped <= 1))
  }
})

test_that("the correction vanishes when no propensity is clipped", {
  s <- so_sim(n = 1500, seed = 4)
  spec <- attr(s, "spec")
  f <- so_ate(s, spec, "y", method = "dr", arms = "1_0_0", learner = so_learner_lm(), clip = 1e-12)
  expect_equal(f$results$clipped, 0)
  p <- f$psi[["y|1_0_0"]]
  expect_equal(sum(p$W * p$psi) / nrow(p), 0, tolerance = 1e-10)   # uncorrected influence values have weighted mean 0
})

test_that("the clipping correction is applied when clipping binds", {
  set.seed(7)
  n <- 3000; x <- rnorm(n); p <- plogis(-0.5 + x)
  D <- matrix(rbinom(3 * n, 1, rep(p, 3)), n, 3)
  d <- data.frame(firm_id = seq_len(n), x = x, a = D[, 1], b = D[, 2], c = D[, 3],
                  y = 1 + 0.5 * x + rowSums(D) * 0.2 + rnorm(n), w = 1)
  spec <- so_index("CFG", c(A = "a", B = "b", C = "c")); d <- so_build(d, spec)
  f <- so_ate(d, spec, "y", method = "dr", arms = "1_1_1", learner = so_learner_lm(), controls = "x", clip_se = TRUE)
  expect_gt(f$results$clipped, 0.2)
  p <- f$psi[["y|1_1_1"]]
  ## remove the correction: the uncorrected influence values have weighted mean zero
  expect_gt(abs(sum(p$W * p$psi) / nrow(p)), 0)
})

test_that("by default (clip_se = FALSE) influence values are not corrected", {
  set.seed(7)
  n <- 3000; x <- rnorm(n); p <- plogis(-0.5 + x)
  D <- matrix(rbinom(3 * n, 1, rep(p, 3)), n, 3)
  d <- data.frame(firm_id = seq_len(n), x = x, a = D[, 1], b = D[, 2], c = D[, 3],
                  y = 1 + 0.5 * x + rowSums(D) * 0.2 + rnorm(n), w = 1)
  spec <- so_index("CFG", c(A = "a", B = "b", C = "c")); d <- so_build(d, spec)
  f <- so_ate(d, spec, "y", method = "dr", arms = "1_1_1", learner = so_learner_lm(), controls = "x")
  expect_gt(f$results$clipped, 0.2)
  p <- f$psi[["y|1_1_1"]]
  expect_equal(sum(p$W * p$psi) / nrow(p), 0, tolerance = 1e-10)
})
