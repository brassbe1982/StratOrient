#' Joint multi-valued AIPW estimation of configuration effects
#'
#' Estimates the mean potential outcome of every configuration on one population
#' (all firms), by cross-fitted augmented inverse-probability weighting for a
#' multi-valued treatment (Cattaneo, 2010):
#' `psi_s = mu_s(X) + 1{S = s} (Y - mu_s(X)) / e_s(X)`, where `e_s(X)` is the
#' generalised propensity score (probability of configuration `s` given the
#' covariates) and `mu_s(X)` the outcome model of configuration `s`. Effects are
#' differences from the baseline, `tau_s = theta_s - theta_baseline`, and all of
#' them, and any contrast of them (for example superadditivity), refer to the same
#' population, unlike the pairwise estimators of [so_ate()], whose arms each use
#' their own two-arm subsample.
#'
#' @inheritParams so_ate
#' @param baseline Baseline configuration. Default: the first configuration of
#'   `spec` (`0_..._0`).
#' @param ps Generalised propensity model: `"multinom"` (multinomial logit with
#'   'nnet', the default when it is installed) or `"learner"` (one-versus-rest
#'   probabilities from `learner`, normalised to sum to one).
#' @param clip Lower bound for the generalised propensity scores. Default 0.01. `results`
#'   report the share of firms whose generalised propensity of the arm is clipped
#'   (`clipped`); see [so_ate()] on what clipping does to the standard errors.
#' @param clip_se Experimental clipping term for linear outcome models (`FALSE`, `TRUE` or
#'   `"crossfit"`, `"full"`); see [so_ate()]. Default `FALSE`.
#' @param trim Optional: drop firms whose smallest generalised propensity is below
#'   `trim` (the multi-valued overlap rule of Crump et al., 2009); the estimates
#'   then refer to the population with overlap. Default `NULL`.
#' @return An object of class `"so_ate"` (method `"aipw_joint"`, panel
#'   `"joint"`), usable with [so_contrast_test()], [so_evalue()] and
#'   [so_agreement()], with the additional element `means` (mean potential outcome
#'   of every configuration, with standard errors). With `cluster`, `results` and
#'   contrasts get `SE_cluster` (see [so_cluster_se()]); `means` keeps `SE` and
#'   `SE_design`.
#' @references Cattaneo, M. D. (2010). Efficient semiparametric estimation of
#'   multi-valued treatment effects under ignorability. *Journal of Econometrics*,
#'   155(2), 138-154. \doi{10.1016/j.jeconom.2009.09.023}
#' @examples
#' s <- so_sim(n = 3000, seed = 21)
#' spec <- attr(s, "spec")
#' fit <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
#' fit
#' so_contrast_test(fit, so_contrast_superadditivity(3))
#' @export
so_ate_joint <- function(data, spec, outcomes, baseline = NULL, weights = "w", controls = NULL, factors = NULL,
                         top = NULL, folds = 3L, clip = 0.01, seed = 42L, learner = so_learner_ranger(),
                         ps = c("multinom", "learner"), trim = NULL, id = "firm_id", label = "",
                         cluster = NULL, clip_se = FALSE) {
  ps <- match.arg(ps)
  if (ps == "multinom" && !requireNamespace("nnet", quietly = TRUE)) ps <- "learner"
  stopifnot(inherits(spec, "so_index"), inherits(learner, "so_learner"))
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  if (!is.null(cluster) && !cluster %in% names(data)) stop("Columns not found: ", cluster, call. = FALSE)
  a <- .diag_args(spec, NULL, baseline, controls, factors, top)
  baseline <- if (is.null(baseline)) spec$configurations[1] else baseline
  if (!id %in% names(data)) data[[id]] <- seq_len(nrow(data))
  cfg_all <- as.character(data[[spec$name]])
  res <- list(); psi <- list(); means <- list()
  for (o in outcomes) {
    keep <- !is.na(cfg_all) & !is.na(data[[o]])
    sub <- data[keep, , drop = FALSE]; S <- cfg_all[keep]
    lev <- intersect(spec$configurations, unique(S))
    if (!baseline %in% lev) stop("The baseline ", baseline, " has no firms.", call. = FALSE)
    Y <- as.numeric(sub[[o]]); W <- as.numeric(sub[[weights]]); W <- W / mean(W)
    X <- so_covariates(sub, a$controls, a$factors, a$top)
    n <- nrow(sub)
    fl <- .kfolds(n, folds, seed)
    Psi <- matrix(NA_real_, n, length(lev), dimnames = list(NULL, lev))
    E <- matrix(NA_real_, n, length(lev), dimnames = list(NULL, lev))
    R <- rep(NA_real_, n)   # out-of-fold residual of each firm's own-configuration outcome model
    parts <- stats::setNames(lapply(lev, function(s) list()), lev)   # fold fits, for the cross-fit clipping term
    for (f in fl) {
      tr <- f$train; te <- f$test
      Xtr <- X[tr, , drop = FALSE]; Xte <- X[te, , drop = FALSE]
      E[te, ] <- .gps(ps, learner, Xtr, S[tr], Xte, lev)
      for (s in lev) {
        i_s <- tr[S[tr] == s]
        if (length(i_s) >= 2) parts[[s]][[length(parts[[s]]) + 1]] <- list(fit = i_s, test = te)
        mu <- if (length(i_s) >= 2) .fit_reg(learner, X[i_s, , drop = FALSE], Y[i_s], Xte) else rep(mean(Y[tr]), length(te))
        e <- pmax(E[te, s], clip)
        Psi[te, s] <- mu + (S[te] == s) * (Y[te] - mu) / e
        own <- S[te] == s; R[te[own]] <- (Y[te] - mu)[own]
      }
    }
    Ec <- pmax(E, clip)
    clipped <- colMeans(E < clip)
    ok <- if (is.null(trim)) rep(TRUE, n) else apply(E, 1, min) >= trim
    ## clipping-aware influence values (linear outcome models, no trimming), as in so_ate():
    ## where a generalised propensity is clipped, the error of the outcome model of that
    ## configuration enters its mean to first order
    CR <- matrix(0, n, length(lev), dimnames = list(NULL, lev))
    mode <- .clip_mode(clip_se)
    if (mode != "none" && learner$type == "lm" && all(ok) && any(clipped > 0))
      for (s in lev) if (clipped[[s]] > 0)
        CR[, s] <- if (mode == "full") .clip_correction(X, S == s, R, W * (1 - (S == s) / Ec[, s])) else
          .clip_correction_cf(X, Y, parts[[s]], W * (1 - (S == s) / Ec[, s]))
    Psi <- Psi[ok, , drop = FALSE]; Wk <- W[ok] / mean(W[ok]); ids <- sub[[id]][ok]; nk <- sum(ok)
    CR <- CR[ok, , drop = FALSE]
    theta <- colSums(Wk * Psi) / sum(Wk)
    phi_m <- sweep(Psi, 2, theta) + CR / Wk
    means[[o]] <- data.frame(configuration = lev, outcome = o, mean = unname(theta),
                             SE = sqrt(colMeans(Wk * phi_m^2) / nk), SE_design = sqrt(colMeans(Wk^2 * phi_m^2) / nk),
                             stringsAsFactors = FALSE)
    for (s in setdiff(lev, baseline)) {
      tau <- theta[[s]] - theta[[baseline]]
      phi <- phi_m[, s] - phi_m[, baseline]   # = Psi_s - Psi_b - tau, plus the clipping corrections
      se <- sqrt(mean(Wk * phi^2) / nk); se_d <- sqrt(mean(Wk^2 * phi^2) / nk)
      res[[length(res) + 1]] <- data.frame(configuration = s, outcome = o, ATE = tau, SE = se,
                                           tstat = tau / se, n = nk, SE_design = se_d,
                                           clipped = unname(clipped[[s]]), stringsAsFactors = FALSE)
      psi[[paste(o, s, sep = "|")]] <- data.frame(id = ids, W = Wk, n = nk, psi = phi)
    }
  }
  out <- do.call(rbind, res); names(out)[1] <- spec$name
  mn <- do.call(rbind, means); names(mn)[1] <- spec$name; rownames(mn) <- NULL
  fit <- structure(list(results = out, psi = psi, means = mn, method = "aipw_joint", panel = "joint",
                        baseline = baseline, arms = unique(out[[spec$name]]), outcomes = outcomes, spec = spec,
                        label = label,
                        settings = list(weights = weights, controls = a$controls, factors = a$factors,
                                        top = a$top, folds = folds, clip = clip, seed = seed, learner = learner,
                                        ps = ps, trim = trim)),
                   class = "so_ate")
  if (!is.null(cluster)) fit <- so_cluster_se(fit, data, cluster, id)
  fit
}

## Generalised propensity scores for the test rows (columns in `lev` order)
.gps <- function(ps, learner, Xtr, Str, Xte, lev) {
  if (ps == "multinom") {
    d <- as.data.frame(Xtr); d$.S <- factor(Str, levels = lev)
    f <- suppressWarnings(nnet::multinom(.S ~ ., data = d, trace = FALSE, MaxNWts = 1e6, maxit = 300))
    P <- stats::predict(f, newdata = as.data.frame(Xte), type = "probs")
    if (is.null(dim(P))) P <- cbind(1 - P, P)
    P <- matrix(P, nrow = nrow(Xte)); colnames(P) <- levels(d$.S)[seq_len(ncol(P))]
    out <- matrix(0, nrow(Xte), length(lev), dimnames = list(NULL, lev))
    out[, colnames(P)] <- P
    out
  } else {
    P <- vapply(lev, function(s) {
      t <- as.integer(Str == s)
      if (length(unique(t)) < 2) rep(mean(t), nrow(Xte)) else .fit_prob(learner, Xtr, t, Xte)
    }, numeric(nrow(Xte)))
    if (is.null(dim(P))) P <- matrix(P, nrow = nrow(Xte))
    P <- pmax(P, 1e-6)
    P / rowSums(P)
  }
}
