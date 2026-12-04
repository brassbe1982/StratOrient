## Gap test, few-cluster inference and the cross-fit clipping term (0.1.0.9000)

sim_clip <- function(n = 3000, seed = 7) {
  set.seed(seed)
  x <- rnorm(n); p <- plogis(-0.5 + x)
  D <- matrix(rbinom(3 * n, 1, rep(p, 3)), n, 3)
  d <- data.frame(firm_id = seq_len(n), x = x, a = D[, 1], b = D[, 2], c = D[, 3],
                  y = 1 + 0.5 * x + rowSums(D) * 0.2 + rnorm(n), w = 1)
  spec <- so_index("CFG", c(A = "a", B = "b", C = "c"))
  list(d = so_build(d, spec), spec = spec)
}

test_that(".clip_correction_cf matches explicit fold-by-fold lm() fits", {
  set.seed(2)
  n <- 300; X <- cbind(x1 = rnorm(n), x2 = rnorm(n)); X <- cbind(X, x3 = X[, "x1"])   # x3 aliased, as lm() drops it
  Y <- drop(1 + X[, 1] - X[, 2] + rnorm(n)); wgt <- runif(n, -1, 1)
  f <- sample(rep(1:3, length.out = n)); grp <- rbinom(n, 1, 0.5) == 1
  parts <- lapply(1:3, function(k) list(fit = which(f != k & grp), test = which(f == k)))
  cr <- StratOrient:::.clip_correction_cf(X, Y, parts, wgt)
  manual <- numeric(n)
  for (p in parts) {
    d <- as.data.frame(X[p$fit, ]); d$.y <- Y[p$fit]
    m <- lm(.y ~ ., data = d); b <- coef(m); kept <- !is.na(b)
    Xt <- cbind(1, X)[, kept, drop = FALSE]
    a <- colSums(wgt[p$test] * Xt[p$test, , drop = FALSE])
    manual[p$fit] <- manual[p$fit] + drop(Xt[p$fit, , drop = FALSE] %*% solve(crossprod(Xt[p$fit, , drop = FALSE]), a)) *
      residuals(m)
  }
  expect_equal(cr, manual, tolerance = 1e-8)
  ## the term sums to zero within each fit (normal equations), hence overall
  expect_equal(sum(cr), 0, tolerance = 1e-8)
})

test_that("clip_se = TRUE uses the cross-fit term; \"full\" keeps the 0.0.0.9010 term", {
  z <- sim_clip()
  args <- list(z$d, z$spec, "y", method = "dr", arms = "1_1_1", learner = so_learner_lm(), controls = "x")
  f0 <- do.call(so_ate, args)
  f1 <- do.call(so_ate, c(args, clip_se = TRUE))
  f2 <- do.call(so_ate, c(args, clip_se = "crossfit"))
  f3 <- do.call(so_ate, c(args, clip_se = "full"))
  expect_gt(f1$results$clipped, 0.2)
  expect_equal(f1$results$ATE, f0$results$ATE)                 # point estimates unchanged
  expect_equal(f1$results$SE, f2$results$SE)
  expect_false(isTRUE(all.equal(f1$results$SE, f0$results$SE)))
  expect_false(isTRUE(all.equal(f1$results$SE, f3$results$SE)))
  p1 <- f1$psi[["y|1_1_1"]]
  expect_equal(sum(p1$W * p1$psi) / nrow(p1), 0, tolerance = 1e-10)   # cross-fit term sums to zero
  expect_error(do.call(so_ate, c(args, clip_se = "yes")), "clip_se")
  jt0 <- so_ate_joint(z$d, z$spec, "y", learner = so_learner_lm(), controls = "x", clip = 0.05)
  jt1 <- so_ate_joint(z$d, z$spec, "y", learner = so_learner_lm(), controls = "x", clip = 0.05, clip_se = TRUE)
  expect_equal(jt1$results$ATE, jt0$results$ATE)
  k <- jt1$results$clipped > 0
  expect_true(any(k))
  expect_false(isTRUE(all.equal(jt1$results$SE[k], jt0$results$SE[k])))
})

test_that("so_gap_test reproduces the two contrasts and the influence-value SE", {
  s <- so_sim(n = 3000, seed = 5, het = 0.5, complementarity = 0, weights = FALSE)
  spec <- attr(s, "spec"); sa <- so_contrast_superadditivity(3)
  pw <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
  jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
  g <- so_gap_test(pw, jt, sa, name = "SA")
  expect_equal(g$L_pair, so_contrast_test(pw, sa)$Surplus)
  expect_equal(g$L_joint, so_contrast_test(jt, sa)$Surplus)
  expect_equal(g$Gap, g$L_pair - g$L_joint)
  ## manual SE from the firm-level contributions
  contrib <- function(fit) {
    P <- do.call(rbind, lapply(names(sa$coef), function(a) {
      q <- fit$psi[[paste("y", a, sep = "|")]]
      data.frame(id = q$id, u = sa$coef[[a]] * q$W * q$psi / q$n)
    }))
    tapply(P$u, P$id, sum)
  }
  up <- contrib(pw); uj <- contrib(jt); ids <- union(names(up), names(uj))
  a <- up[ids]; b <- uj[ids]; a[is.na(a)] <- 0; b[is.na(b)] <- 0
  expect_equal(g$SE, sqrt(sum((a - b)^2)))
  expect_equal(g$n_firms, length(ids))
  expect_false("SE_cluster" %in% names(g))
  expect_error(so_gap_test(jt, jt, sa), "pairwise")
  expect_error(so_gap_test(pw, pw, sa), "so_ate_joint")
})

test_that("so_gap_test detects the gap under heterogeneity, not without it", {
  het <- so_sim(n = 8000, seed = 11, het = 0.6, complementarity = 0, weights = FALSE)
  hom <- so_sim(n = 8000, seed = 11, het = 0, complementarity = 0, weights = FALSE)
  sa <- so_contrast_superadditivity(3)
  gap <- function(s) {
    spec <- attr(s, "spec")
    so_gap_test(so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), clip = 0.01),
                so_ate_joint(s, spec, "y", learner = so_learner_lm()), sa)
  }
  expect_gt(abs(gap(het)$z), 2.5)
  expect_lt(abs(gap(hom)$z), 2.5)
})

test_that("so_gap_test with clusters adds SE_cluster, t(G - 1) and the wild bootstrap", {
  s <- so_sim(n = 3000, seed = 6, het = 0.5, complementarity = 0, n_survey = 15, tau_sd = 0.5)
  spec <- attr(s, "spec"); sa <- so_contrast_superadditivity(3)
  pw <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "survey")
  jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = "survey")
  g <- so_gap_test(pw, jt, sa, wild = TRUE, B = 199)
  expect_true(all(c("SE_cluster", "z_cluster", "G", "p_t", "p_wild") %in% names(g)))
  expect_equal(g$G, 15)
  expect_true(g$p_wild >= 0 && g$p_wild <= 1)
  expect_gt(g$p_t, 2 * pnorm(-abs(g$z_cluster)))   # t(G - 1) with CR1 is more conservative
})

test_that("so_wild_cluster matches SE_cluster and adds few-cluster inference", {
  s <- so_sim(n = 2000, seed = 4, n_survey = 12, tau_sd = 0.5)
  spec <- attr(s, "spec"); sa <- so_contrast_superadditivity(3)
  dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "survey")
  w <- so_wild_cluster(dr, list(SA = sa), B = 199)
  arms <- w[w$target != "SA", ]
  expect_equal(arms$SE_cluster, dr$results$SE_cluster[match(arms$target, dr$results$config)])
  expect_equal(arms$estimate, dr$results$ATE[match(arms$target, dr$results$config)])
  expect_equal(w$SE_cluster[w$target == "SA"], so_contrast_test(dr, sa)$SE_cluster)
  expect_equal(w$SE_CR1, w$SE_cluster * sqrt(12 / 11))
  expect_true(all(w$G == 12))
  expect_true(all(w$p_wild >= 0 & w$p_wild <= 1))
  expect_true(all(w$lower_wild < w$estimate & w$estimate < w$upper_wild))
  expect_true(all(w$top_share > 0 & w$top_share <= 1))
  ## Rademacher draws are enumerated when 2^G <= B
  r <- so_wild_cluster(dr, arms = TRUE, B = 5000, type = "rademacher")
  expect_true(all(r$B_wild == 2^12))
  ## under a null equal to the estimate the restricted p-value is 1
  one <- so_wild_cluster(dr, arms = TRUE, null = dr$results$ATE[1], B = 199)
  expect_equal(one$p_wild[1], 1)
  ## a named null applies to its target only
  a2 <- dr$results$config[2]
  nn <- so_wild_cluster(dr, arms = TRUE, null = stats::setNames(dr$results$ATE[2], a2), B = 199)
  expect_equal(nn$p_wild[nn$target == a2], 1)
  expect_equal(nn$p_normal[nn$target != a2], w$p_normal[w$target %in% nn$target[nn$target != a2]])
  ## without the bootstrap only the analytic columns
  a <- so_wild_cluster(dr, wild = FALSE)
  expect_false("p_wild" %in% names(a))
  expect_error(so_wild_cluster(so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())), "clusters")
  expect_error(so_wild_cluster(dr, list(sa)), "named list")
})

test_that("so_wild_cluster works for joint fits", {
  s <- so_sim(n = 2000, seed = 8, n_survey = 10, tau_sd = 0.5)
  spec <- attr(s, "spec")
  jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm(), cluster = "survey")
  w <- so_wild_cluster(jt, list(SA = so_contrast_superadditivity(3)), B = 199)
  expect_equal(nrow(w), length(jt$arms) + 1)
  expect_equal(w$SE_cluster[w$target == "SA"], so_contrast_test(jt, so_contrast_superadditivity(3))$SE_cluster)
})

test_that("the wild cluster bootstrap keeps size where normal critical values do not", {
  skip_on_cran()
  ## weighted mean with G = 8 clusters and a cluster-level component: the clustered z-test
  ## over-rejects; the restricted wild bootstrap-t is close to the nominal level
  set.seed(3)
  g <- rep(1:8, each = 50); n <- length(g); m <- as.numeric(rowsum(rep(1 / n, n), g))
  rej <- replicate(400, {
    v <- rnorm(8)[g] + rnorm(n)
    est <- mean(v); S <- as.numeric(rowsum((v - est) / n, g))
    c(normal = abs(est / sqrt(sum(S^2))) > 1.96,
      wild = StratOrient:::.wild_t(S, m, est, 0, 199, "webb", 0.95)[["p_wild"]] < 0.05)
  })
  expect_gt(mean(rej["normal", ]), 0.08)
  expect_lt(mean(rej["wild", ]), 0.08)
})
