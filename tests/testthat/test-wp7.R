## WP-7: trimming, stacked learner, joint multi-valued AIPW, bootstrap, Oster
## bounds and report tables

test_that("trimming: NULL leaves estimates unchanged, a threshold drops firms", {
  s <- so_sim(n = 1500, seed = 31); spec <- attr(s, "spec")
  f0 <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm())
  f1 <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm(), trim = NULL)
  expect_identical(f0$results, f1$results)
  ft <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm(), trim = 0.1)
  expect_true(all(ft$results$n <= f0$results$n))
  expect_true(any(ft$results$n < f0$results$n))
  expect_equal(ft$settings$trim, 0.1)
  expect_equal(StratOrient:::.trim_keep(c(0.01, 0.5, 0.99, NA), 0.05), c(FALSE, TRUE, FALSE, TRUE))
  fd <- so_ate(s, spec, "y", method = "dml", arms = "1_1_1", learner = so_learner_lm(), trim = 0.1)
  expect_lte(fd$results$n, nrow(s))
})

test_that("stacked learner: convex weights and dispatch", {
  g <- StratOrient:::.simplex_grid(3, 0.25)
  expect_true(all(abs(rowSums(g) - 1) < 1e-12)); expect_true(all(g >= 0))
  expect_equal(nrow(g), 15L)
  st <- so_learner_stack(list(so_learner_lm(), so_learner_lm()), folds = 2L)
  expect_s3_class(st, "so_learner"); expect_equal(st$type, "stack")
  expect_output(print(st), "stack of 2 learners")
  set.seed(1)
  X <- matrix(stats::rnorm(400), 200); y <- X[, 1] + stats::rnorm(200)
  p <- StratOrient:::.fit_reg(st, X, y, X[1:5, , drop = FALSE])
  expect_length(p, 5); expect_true(all(is.finite(p)))
  t <- as.integer(X[, 2] + stats::rnorm(200) > 0)
  q <- StratOrient:::.fit_prob(st, X, t, X[1:5, , drop = FALSE])
  expect_true(all(q >= 0 & q <= 1))
  skip_if_not_installed("ranger")
  s <- so_sim(n = 1200, seed = 32)
  f <- so_ate(s, attr(s, "spec"), "y", method = "dml", arms = "1_1_1",
              learner = so_learner_stack(list(so_learner_lm(), so_learner_ranger(num.trees = 50L)), folds = 2L))
  expect_true(is.finite(f$results$ATE))
})

test_that("joint AIPW: one population, contrasts, means and the learner GPS", {
  s <- so_sim(n = 2000, seed = 33); spec <- attr(s, "spec")
  ps <- if (requireNamespace("nnet", quietly = TRUE)) "multinom" else "learner"
  f <- so_ate_joint(s, spec, c("y", "y_bin"), learner = so_learner_lm(), ps = ps)
  expect_s3_class(f, "so_ate"); expect_equal(f$method, "aipw_joint")
  expect_equal(nrow(f$results), 14L)
  expect_true(all(f$results$n == 2000))
  expect_true(all(f$results$SE_design >= f$results$SE * 0.99))
  m <- f$means[f$means$outcome == "y", ]
  expect_equal(m$mean[m$config == "1_1_1"] - m$mean[m$config == "0_0_0"],
               f$results$ATE[f$results$outcome == "y" & f$results$config == "1_1_1"])
  ## one shared population: the joint contrast equals the same contrast of the ATEs
  ct <- so_contrast_test(f, so_contrast_superadditivity(3))
  a <- stats::setNames(f$results$ATE[f$results$outcome == "y"], f$results$config[f$results$outcome == "y"])
  expect_equal(ct$Surplus[ct$outcome == "y"], unname(a["1_1_1"] - a["1_0_0"] - a["0_1_0"] - a["0_0_1"]))
  expect_true(all(is.finite(ct$SE)))
  ## estimates within reach of the truth (homogeneous effects for y)
  tr <- so_truth(s, "all")
  r <- f$results[f$results$outcome == "y", ]
  expect_lt(max(abs(r$ATE - tr$ATE_y[match(r$config, tr$configuration)]) / r$SE_design), 4)
  fl <- so_ate_joint(s, spec, "y", learner = so_learner_lm(), ps = "learner", trim = 0.01)
  expect_equal(fl$settings$ps, "learner")
  expect_lte(fl$results$n[1], 2000)
  expect_error(so_ate_joint(s, spec, "y", baseline = "9_9_9", learner = so_learner_lm()), "baseline")
})

test_that("bootstrap: replicate estimates, contrasts and clusters", {
  s <- so_sim(n = 900, seed = 34); spec <- attr(s, "spec")
  b <- so_bootstrap(s, spec, "y", B = 8, method = "dr", learner = so_learner_lm(), arms = c("1_0_0", "1_1_1"),
                    contrasts = list(`D | all` = so_contrast(c(`1_1_1` = 1, `1_0_0` = -1), baseline = "0_0_0")))
  e <- b$estimates
  expect_equal(nrow(e), 3L)
  expect_equal(e$target, c("1_0_0", "1_1_1", "D | all"))
  expect_equal(e$estimate[3], e$estimate[2] - e$estimate[1])
  expect_true(all(e$SE_boot > 0)); expect_true(all(e$lower < e$upper))
  expect_equal(dim(b$replicates), c(8L, 3L))
  s$clu <- rep(1:30, length.out = nrow(s))
  bc <- so_bootstrap(s, spec, "y", B = 5, cluster = "clu", method = "dr", learner = so_learner_lm(),
                     arms = "1_1_1")
  expect_equal(bc$estimates$B_valid, 5)
})

test_that("Oster bounds: algebra and output", {
  s <- so_sim(n = 2000, seed = 35); spec <- attr(s, "spec")
  o <- so_oster(s, spec, "y", arms = c("1_0_0", "1_1_1"))
  expect_equal(nrow(o), 2L)
  expect_true(all(c("beta_short", "beta_controls", "beta_star", "Rmax", "robust") %in% names(o)))
  expect_equal(o$Rmax, pmin(1, 1.3 * o$R2_controls))
  bs <- o$beta_controls - (o$beta_short - o$beta_controls) * (o$Rmax - o$R2_controls) /
    (o$R2_controls - o$R2_short)
  expect_equal(o$beta_star, bs)
  o2 <- so_oster(s, spec, "y", arms = "1_1_1", delta = 0)
  expect_equal(o2$beta_star, o2$beta_controls)
})

test_that("report tables: long, wide and every export format", {
  s <- so_sim(n = 1200, seed = 36); spec <- attr(s, "spec")
  dr <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm())
  dm <- so_ate(s, spec, "y", method = "dml", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm())
  lg <- so_effects_table(DR = dr, DML = dm)
  expect_equal(nrow(lg), 4L)
  expect_equal(lg$SE, c(dr$results$SE_design, dm$results$SE_design))
  expect_equal(lg$upper - lg$estimate, stats::qnorm(0.975) * lg$SE)
  lg2 <- so_effects_table(list(DR = dr), se = "SE")
  expect_equal(lg2$SE, dr$results$SE)
  w <- so_effects_table(DR = dr, DML = dm, wide = TRUE, digits = 2)
  expect_equal(names(w), c("outcome", "target", "DR", "DML"))
  expect_match(w$DR[1], "^-?[0-9]+[.][0-9]{2}[*]{0,3} [(]")
  expect_match(w$DR[1], "\\([0-9.]+\\)$")
  for (ext in c("csv", "tex", "md", "html")) {
    f <- tempfile(fileext = paste0(".", ext))
    so_export_table(w, f, caption = "Effects & tests")
    expect_true(file.exists(f))
    txt <- paste(readLines(f), collapse = "\n")
    if (ext == "tex") { expect_match(txt, "\\begin{tabular}{llcc}", fixed = TRUE); expect_match(txt, "Effects \\& tests", fixed = TRUE) }
    if (ext == "html") expect_match(txt, "Effects &amp; tests", fixed = TRUE)
  }
  expect_error(so_export_table(w, tempfile(fileext = ".xyz")), "Unknown table format")
  skip_if_not_installed("flextable"); skip_if_not_installed("officer")
  f <- tempfile(fileext = ".docx"); so_export_table(w, f)
  expect_gt(file.size(f), 1000)
})
