test_that("simulator: known effects, configurations and truth populations", {
  s <- so_sim(n = 800, seed = 3)
  expect_equal(nrow(s), 800L)
  expect_s3_class(s$config, "factor")
  tr <- so_truth(s, "all")
  expect_equal(tr$ATE_y, c(0, 0.10, 0.15, 0.25, 0.30, 0.40, 0.45, 0.75))
  expect_equal(attr(tr, "superadditivity")[["y"]], 0.20)
  tp <- so_truth(s, "pair")
  expect_equal(tp$ATE_y, tr$ATE_y)                 # homogeneous effects for y
  expect_false(isTRUE(all.equal(tp$ATE_y_bin, tr$ATE_y_bin)))   # heterogeneous for y_bin
  expect_equal(tp$ATE_y_bin[1], 0)
  sn <- so_sim(n = 400, seed = 3, nonlinear = TRUE)
  expect_true(attr(sn, "dgp")$nonlinear)
  expect_error(so_truth(data.frame(x = 1)), "Not an so_sim")
})

test_that("overlap-weighted truth: probabilities, clipping and the DML target", {
  s <- so_sim(n = 1500, seed = 12)
  P <- StratOrient:::.config_probs(s, attr(s, "dgp"))
  expect_equal(unname(rowSums(P)), rep(1, nrow(s)), tolerance = 1e-12)
  p <- mean(P[, "1_1_1"])
  expect_lt(abs(p - mean(s$config == "1_1_1")), 3 * sqrt(p * (1 - p) / nrow(s)))   # calibration
  ow <- so_truth(s, "overlap")
  expect_equal(attr(ow, "population"), "overlap")
  ## homogeneous effects: without clipping the overlap truth equals tau exactly
  expect_equal(so_truth(s, "overlap", clip = 0)$ATE_y, so_truth(s, "pair")$ATE_y, tolerance = 1e-12)
  ## with clipping it moves only slightly
  expect_lt(max(abs(ow$ATE_y - so_truth(s, "pair")$ATE_y)), 0.05)
  expect_false(isTRUE(all.equal(ow$ATE_y_bin, so_truth(s, "pair")$ATE_y_bin)))
  g <- attr(s, "dgp"); g$ca <- NULL; attr(s, "dgp") <- g
  expect_error(so_truth(s, "overlap"), "does not store")
})

test_that("covariate matrix keeps top categories and drops the first level", {
  d <- data.frame(a = 1:6, f = c("x", "x", "x", "y", "y", "z"), stringsAsFactors = FALSE)
  X <- so_covariates(d, "a", c(sector = "f"), top = 2)
  ## top 2 = x, y; z pooled into Other_Sector, which sorts first and is dropped
  expect_equal(colnames(X), c("a", "sec_colx", "sec_coly"))
  expect_true(all(X[, -1] %in% c(0, 1)))
  expect_error(so_covariates(d, "nope"), "not found")
})

test_that("DR and DML with linear nuisances recover known effects", {
  s <- so_sim(n = 4000, seed = 11, weights = FALSE)
  spec <- attr(s, "spec"); tr <- so_truth(s)
  for (m in c("dr", "dml")) {
    fit <- so_ate(s, spec, "y", method = m, learner = so_learner_lm())
    expect_s3_class(fit, "so_ate")
    r <- fit$results
    err <- r$ATE - tr$ATE_y[match(r$config, tr$configuration)]
    expect_lt(max(abs(err) / r$SE), 3.5)
    expect_true(all(r$SE > 0)); expect_equal(r$SE, r$SE_design)   # unit weights
  }
  expect_output(print(fit), "DML effects vs 0_0_0")
})

test_that("contrast standard errors aggregate influence values", {
  s <- so_sim(n = 3000, seed = 5)
  spec <- attr(s, "spec")
  fit <- so_ate(s, spec, c("y", "y_bin"), method = "dml", learner = so_learner_lm())
  ## a single-arm contrast reproduces the arm's own estimate and SE
  one <- so_contrast_test(fit, so_contrast(c("1_0_0" = 1), "0_0_0"))
  r <- fit$results[fit$results$config == "1_0_0", ]
  expect_equal(one$Surplus, r$ATE)
  expect_equal(one$SE, r$SE)
  expect_equal(one$SE_design, r$SE_design)
  sa <- so_contrast_test(fit, so_contrast_superadditivity(3), name = "SA")
  expect_equal(sa$Contrast, c("SA", "SA"))
  expect_equal(sa$Surplus, sa$ATE_joint - sa$Sum_single)
  expect_true(all(sa$SE_design >= sa$SE))       # weights vary, so the design SE is larger
  expect_lt(abs(sa$Surplus[1] - 0.2) / sa$SE[1], 3.5)
  expect_error(so_contrast_test(fit, so_contrast_superadditivity(3, given = 1)), "baseline")
  int <- so_ate(s, spec, "y", method = "dr", baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1"),
                learner = so_learner_lm())
  expect_equal(nrow(so_contrast_test(int, so_contrast_superadditivity(3, given = 1))), 1L)
})

test_that("interaction panels follow the design", {
  s <- so_sim(n = 2000, seed = 9)
  spec <- attr(s, "spec")
  spec$design <- so_design("alternative_baseline", K = 3,
                           interaction = list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1")))
  fit <- so_ate(s, spec, "y", method = "dml", panel = "interaction", learner = so_learner_lm())
  expect_equal(fit$baseline, "1_0_0")
  expect_equal(as.character(fit$results$config), c("1_0_1", "1_1_0", "1_1_1"))
  spec$design$interaction <- NULL
  expect_error(so_ate(s, spec, "y", panel = "interaction"), "no interaction panel")
})

test_that("heterogeneity, agreement and E-values", {
  s <- so_sim(n = 3000, seed = 21)
  spec <- attr(s, "spec")
  half <- s$x1 > 0
  a <- so_ate(s[half, ], spec, "y", method = "dml", learner = so_learner_lm(), label = "A")
  b <- so_ate(s[!half, ], spec, "y", method = "dml", learner = so_learner_lm(), label = "B")
  h <- so_heterogeneity(a, b)
  expect_equal(h$Diff, h$ATE_a - h$ATE_b)
  expect_equal(h$z_het, h$Diff / h$SE_diff)
  expect_equal(attr(h, "samples"), c("A", "B"))
  dr <- so_ate(s, spec, c("y", "y_bin"), method = "dr", learner = so_learner_lm())
  dml <- so_ate(s, spec, c("y", "y_bin"), method = "dml", learner = so_learner_lm())
  ag <- so_agreement(dr, dml)
  expect_gte(ag$sign_agreement, 80); expect_gt(ag$correlation, 0.8)
  ev <- so_evalue(dml, s, binary = "y_bin", continuous = "y")
  expect_true(all(ev$E >= 1, na.rm = TRUE))
  expect_true(all(ev$E_CI <= ev$E, na.rm = TRUE))
  p0 <- stats::weighted.mean(s$y_bin[s$config == "0_0_0"], s$w[s$config == "0_0_0"])
  eb <- ev[ev$outcome == "y_bin", ]
  expect_equal(eb$p0[1], p0)
  expect_equal(eb$RR, (p0 + eb$ATE) / p0)
  expect_equal(so_stars(c(3, 2, 1.7, 0.5, NA)), c("***", "**", "*", "", ""))
})

test_that("the series' ranger learner runs and is reproducible", {
  skip_if_not_installed("ranger")
  skip_on_cran()
  s <- so_sim(n = 1500, seed = 2)
  spec <- attr(s, "spec")
  f1 <- so_ate(s, spec, "y", method = "dml", arms = c("1_1_1"))
  f2 <- so_ate(s, spec, "y", method = "dml", arms = c("1_1_1"))
  expect_identical(f1$results, f2$results)
  f3 <- so_ate(s, spec, "y", method = "dr", arms = "1_0_0", ps_dr = "learner")
  expect_true(is.finite(f3$results$ATE))
  expect_output(print(so_learner_ranger()), "100 trees")
})
