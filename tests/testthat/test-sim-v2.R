## so_sim() extensions for the second Monte Carlo study (0.0.0.9009)

test_that("surveys are nested in countries and add a survey column", {
  s <- so_sim(n = 1500, seed = 41, n_survey = 30, survey_sd = 0.4)
  expect_true("survey" %in% names(s))
  expect_lte(length(unique(s$survey)), 30L)
  expect_true(all(tapply(s$country, s$survey, function(v) length(unique(v))) == 1L))
  expect_false("survey" %in% names(so_sim(n = 200, seed = 41)))
  expect_null(attr(so_sim(n = 200, seed = 41, n_survey = 10), "dgp")[["m"]])  # intercepts only: no effect modifier
})

test_that("informative weights fall with size and have mean one", {
  s <- so_sim(n = 4000, seed = 42, weights = "informative")
  expect_equal(mean(s$w), 1)
  expect_lt(stats::cor(s$w, s$x1), -0.3)
  expect_error(so_sim(n = 100, weights = "yes"), "must be TRUE, FALSE")
})

test_that("heterogeneous effects: truths are weighted means of firm-level effects", {
  s <- so_sim(n = 3000, seed = 43, weights = "informative", het = 0.4, n_survey = 40, tau_sd = 0.3)
  g <- attr(s, "dgp"); m <- g[["m"]]; expect_length(m, 3000L)
  tall <- so_truth(s, "all")
  d <- g$tau - g$tau[["0_0_0"]]
  expect_equal(tall$ATE_y, unname(d) * stats::weighted.mean(m, s$w))
  tp <- so_truth(s, "pair")
  i <- s$config %in% c("1_1_1", "0_0_0")
  expect_equal(tp$ATE_y[tp$configuration == "1_1_1"], d[["1_1_1"]] * stats::weighted.mean(m[i], s$w[i]))
  sa <- so_contrast_superadditivity(3)
  expect_equal(attr(tp, "superadditivity")[["y"]],
               sum(sa$coef * tp$ATE_y[match(names(sa$coef), tp$configuration)]))
  expect_equal(attr(tall, "superadditivity")[["y"]], 0.2 * stats::weighted.mean(m, s$w))
  ## overlap truth without clipping equals the pair truth only for homogeneous effects
  expect_false(isTRUE(all.equal(so_truth(s, "overlap", clip = 0)$ATE_y, tp$ATE_y)))
})

test_that("joint AIPW recovers the all-firm truth under heterogeneity and informative weights", {
  s <- so_sim(n = 6000, seed = 44, weights = "informative", het = 0.4)
  f <- so_ate_joint(s, attr(s, "spec"), "y", learner = so_learner_lm())
  tr <- so_truth(s, "all")
  r <- f$results
  z <- (r$ATE - tr$ATE_y[match(r$config, tr$configuration)]) / r$SE_design
  expect_lt(max(abs(z)), 4)
})

test_that("survey-level effect heterogeneity, not survey intercepts, makes SE_cluster exceed SE_design", {
  ratio <- function(...) {
    s <- so_sim(n = 4000, seed = 452, n_survey = 40, ...)
    f <- so_ate(s, attr(s, "spec"), "y", method = "dr", learner = so_learner_lm(), cluster = "survey",
                arms = "1_1_1")
    f$results$SE_cluster / f$results$SE_design
  }
  ## intercepts cancel in the AIPW influence function (same shock in T (Y - mu1)/e and (1 - T)(Y - mu0)/(1 - e))
  expect_lt(abs(ratio(survey_sd = 0.6) - 1), 0.2)
  ## heterogeneous effects across surveys are shared by the firms of a survey
  expect_gt(ratio(tau_sd = 1), 1.4)
})
