## Survey-clustered (cluster-robust) standard errors, version 0.0.0.9008

cl_setup <- function(n = 1500, seed = 81) {
  s <- so_sim(n = n, seed = seed)
  s$firm_id <- paste0("F", s$firm_id)   # character ids, as in WBES
  s$single <- s$firm_id                 # every firm its own cluster
  list(s = s, spec = attr(s, "spec"))
}

## hand computation, independent of the package helper
hand_se <- function(p, g) {
  v <- p$W * p$psi / p$n[1]
  sqrt(sum(tapply(v, g[as.character(p$id)], sum)^2))
}

test_that("singleton clusters give SE_cluster == SE_design (so_ate dr, dml; so_ate_joint)", {
  z <- cl_setup(); s <- z$s; spec <- z$spec
  fits <- list(
    dr = so_ate(s, spec, c("y", "y_bin"), method = "dr", learner = so_learner_lm(), cluster = "single"),
    dml = so_ate(s, spec, "y", method = "dml", learner = so_learner_lm(), cluster = "single"),
    dr_trim = so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), trim = 0.1, cluster = "single"),
    joint = so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = "single"))
  for (f in fits) {
    expect_true("SE_cluster" %in% names(f$results))
    expect_equal(f$results$SE_cluster, f$results$SE_design, tolerance = 1e-10)
    expect_identical(f$settings$cluster, "single")
    ct <- so_contrast_test(f, so_contrast_superadditivity(3))
    expect_equal(ct$SE_cluster, ct$SE_design, tolerance = 1e-10)
    expect_equal(ct$z_cluster, ct$Surplus / ct$SE_cluster)
  }
})

test_that("SE_cluster matches a hand computation with real clusters", {
  z <- cl_setup(); s <- z$s; spec <- z$spec
  g <- stats::setNames(as.character(s$country), s$firm_id)
  for (f in list(so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "country"),
                 so_ate(s, spec, "y", method = "dml", learner = so_learner_lm(), cluster = "country"),
                 so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = "country"))) {
    r <- f$results
    hand <- vapply(seq_len(nrow(r)), function(i)
      hand_se(f$psi[[paste(r$outcome[i], r$config[i], sep = "|")]], g), 0)
    expect_equal(r$SE_cluster, hand, tolerance = 1e-12)
    expect_true(all(r$SE_cluster != r$SE_design))
  }
})

test_that("contrast SE_cluster matches the hand formula", {
  z <- cl_setup(); s <- z$s; spec <- z$spec
  g <- stats::setNames(as.character(s$country), s$firm_id)
  cc <- so_contrast_superadditivity(3)
  for (f in list(so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "country"),
                 so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = "country"))) {
    phi <- do.call(rbind, lapply(names(cc$coef), function(a) {
      p <- f$psi[[paste("y", a, sep = "|")]]
      data.frame(id = p$id, v = cc$coef[[a]] * p$W * p$psi / p$n[1])
    }))
    hand <- sqrt(sum(tapply(phi$v, g[as.character(phi$id)], sum)^2))
    ct <- so_contrast_test(f, cc)
    expect_equal(ct$SE_cluster, hand, tolerance = 1e-12)
  }
})

test_that("cluster = NULL leaves results unchanged; post-hoc equals in-call", {
  z <- cl_setup(); s <- z$s; spec <- z$spec
  a0 <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
  a1 <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = NULL)
  expect_identical(a0, a1)
  expect_false("SE_cluster" %in% names(a0$results))
  expect_null(a0$cluster); expect_false("cluster" %in% names(a0$settings))
  ct0 <- so_contrast_test(a0, so_contrast_superadditivity(3))
  expect_false(any(c("SE_cluster", "z_cluster") %in% names(ct0)))
  j0 <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
  expect_identical(j0, so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = NULL))
  ## post-hoc helper == in-call argument; other columns untouched
  a2 <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "country")
  expect_identical(so_cluster_se(a0, s, "country"), a2)
  expect_identical(a2$results[names(a0$results)], a0$results)
})

test_that("so_cluster_se checks its inputs", {
  z <- cl_setup(n = 800); s <- z$s; spec <- z$spec
  f <- so_ate(s, spec, "y", method = "dr", arms = "1_1_1", learner = so_learner_lm())
  expect_error(so_cluster_se(f, s, "nope"), "Columns not found")
  expect_error(so_ate(s, spec, "y", arms = "1_1_1", learner = so_learner_lm(), cluster = "nope"), "Columns not found")
  expect_error(so_cluster_se(f, s[-(1:50), ], "country"), "not in `data`")
  s2 <- s; s2$country[s2$config %in% c("0_0_0", "1_1_1")][1] <- NA
  expect_error(so_cluster_se(f, s2, "country"), "missing cluster")
  s3 <- rbind(s, transform(s[s$config == "1_1_1", ][1, ], country = "ZZZ"))
  expect_error(so_cluster_se(f, s3, "country"), "more than one cluster")
})

test_that("report tables default to SE_cluster and the note says so", {
  z <- cl_setup(); s <- z$s; spec <- z$spec
  dr <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm(),
               cluster = "country")
  dm <- so_ate(s, spec, "y", method = "dml", arms = c("1_0_0", "1_1_1"), learner = so_learner_lm())
  lg <- so_effects_table(DR = dr)
  expect_equal(lg$SE, dr$results$SE_cluster)
  expect_equal(unique(lg$se_type), "SE_cluster")
  expect_equal(so_effects_table(DR = dr, se = "SE_design")$SE, dr$results$SE_design)
  expect_warning(lw <- so_effects_table(DML = dm, se = "SE_cluster"), "no SE_cluster")
  expect_equal(lw$SE, dm$results$SE_design)
  mix <- so_effects_table(DR = dr, DML = dm, wide = TRUE)
  expect_equal(attr(mix, "se_type"), c(DR = "SE_cluster", DML = "SE_design"))
  expect_equal(attr(mix, "cluster"), c(DR = "country"))
  f <- tempfile(fileext = ".md")
  so_export_table(so_effects_table(DR = dr, wide = TRUE), f)
  txt <- paste(readLines(f), collapse = "\n")
  expect_match(txt, "Standard errors in parentheses: cluster-robust, clustered by country.", fixed = TRUE)
  expect_match(txt, "p < 0.10", fixed = TRUE)
  so_export_table(mix, f)
  txt <- paste(readLines(f), collapse = "\n")
  expect_match(txt, "DR: cluster-robust, clustered by country; DML: design-based", fixed = TRUE)
  so_export_table(mix, f, note = NULL)
  expect_false(any(grepl("Standard errors", readLines(f))))
  so_export_table(data.frame(a = 1), f)
  expect_match(paste(readLines(f), collapse = "\n"), "p < 0.10", fixed = TRUE)
})
