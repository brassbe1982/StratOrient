test_that("wbes_analysis_sample prepares outcomes, controls, catalogue columns and weights", {
  a <- wbes_analysis_sample(wbes_example, verbose = FALSE)
  expect_true(all(c("lnSales_usd", "sales_growth", "firm_age", "log_emp", "exporter10", "w", ".cluster")
                  %in% names(a)))
  expect_equal(mean(a$w), 1)
  expect_true(all(is.na(a$PerfIndMonitorg[a$year < 2018])))       # masked without the raw file
  raw <- data.frame(idstd = wbes_example$idstd, d2 = ifelse(seq_len(nrow(wbes_example)) %% 10 == 0, -9, 1),
                    k8 = ifelse(wbes_example$k8 == 1, 1, 2), wt = 5)
  b <- wbes_analysis_sample(wbes_example, raw = raw, verbose = FALSE)
  expect_true(all(is.na(b$lnSales_usd[seq_len(nrow(b)) %% 10 == 0])))
  expect_equal(attr(b, "preparation")$join$matched, nrow(b))
  ## wbes_example already has k8 (raw 1/2 coding), so the joined item is k8_raw (0/1)
  expect_true(all(b$k8_raw %in% c(0, 1) | is.na(b$k8_raw)))
  expect_warning(wbes_analysis_sample(wbes_example, weights = "population", verbose = FALSE), "No raw weight")
})

test_that("so_trends gives shares by group", {
  spec <- so_catalogue_index("S-FIN")
  d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
  tr <- so_trends(d, spec, by = "wb_region")
  expect_equal(nrow(tr), 8L * length(unique(d$wb_region[!is.na(d$S_FIN)])))
  s <- tapply(tr$share, tr$wb_region, sum)
  expect_true(all(abs(s - 1) < 1e-12))
  expect_error(so_trends(wbes_example, spec), "so_build")
})

test_that("overlap and balance diagnostics", {
  s <- so_sim(n = 2500, seed = 4)
  spec <- attr(s, "spec")
  ov <- so_overlap(s, spec)
  expect_equal(nrow(ov), 7L)
  expect_true(all(ov$ps_min >= 0 & ov$ps_max <= 1))
  expect_true(all(ov$share_clipped >= 0 & ov$share_clipped <= 1))
  expect_true(all(ov$ess_arm <= ov$n_arm + 1e-8))
  b <- so_balance(s, spec, arm = "1_1_1")
  expect_true("x1" %in% b$covariate)
  ## confounding through x1: raw imbalance, reduced by weighting
  expect_gt(abs(b$smd_raw[b$covariate == "x1"]), 0.3)
  expect_lt(abs(b$smd_weighted[b$covariate == "x1"]), abs(b$smd_raw[b$covariate == "x1"]))
  expect_equal(attr(b, "arm"), "1_1_1")
})

test_that("placebo outcomes flag remaining confounding", {
  s <- so_sim(n = 3000, seed = 8)
  spec <- attr(s, "spec")
  ## x1 is a confounder: omitted from the controls it shows up as a placebo effect
  p_bad <- so_placebo(s, spec, "x1", method = "dr", arms = "1_1_1", learner = so_learner_lm(),
                      controls = c("x2", "x3"))
  expect_true(p_bad$flag)
  p_ok <- so_placebo(s, spec, "x3", method = "dr", arms = "1_1_1", learner = so_learner_lm(),
                     controls = c("x1", "x2"))
  expect_false(p_ok$flag)
})

test_that("so_copula fits a trivariate copula of performance outcomes", {
  skip_if_not_installed("TriCopula")
  skip_on_cran()
  spec <- so_catalogue_index("S-FIN")
  d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
  cp <- so_copula(d, spec, c("lnSales_usd", "sales_growth", "emp_growth"), controls = c("firm_age", "log_emp"),
                  arms = c("1_0_0", "1_1_1"))
  expect_s3_class(cp, "so_copula")
  expect_equal(nrow(cp$effects), 6L)
  expect_true(all(c("effect", "std.error", "p.value") %in% names(cp$effects)))
  expect_true(any(grepl("^rho", rownames(cp$dependence))))
  ## simulated truth: account + overdraft + loan raises log sales
  e <- cp$effects
  expect_gt(e$effect[e$configuration == "1_1_1" & e$outcome == "lnSales_usd"], 0)
  expect_output(print(cp), "TriCopula")
  expect_error(so_copula(d, spec, c("lnSales_usd", "sales_growth"), controls = "firm_age"))
})
