#' Covariate matrix for configuration-effect estimation
#'
#' Builds the numeric covariate matrix used by [so_ate()]: continuous controls
#' plus one-hot dummies for the most frequent categories of each factor (other
#' categories pooled into `"Other"`, first level dropped). The top categories are
#' found within `data`, which for [so_ate()] is the two-arm estimation subsample,
#' as in the WBES strategy-index series.
#'
#' @param data A data frame.
#' @param controls Continuous control columns.
#' @param factors Named character vector of factor columns, for example
#'   `c(sector = "stratificationsectorcodex", country = "CNTname")`.
#' @param top Number of top categories kept for each factor (recycled). Default
#'   `c(20, 15)`.
#' @return A numeric matrix with syntactically valid, unique column names; missing
#'   values are set to 0.
#' @examples
#' X <- so_covariates(wbes_example, c("nyearsOper", "l1", "femOwner"),
#'                    c(sector = "sector_MS", country = "CNTname"), top = c(3, 5))
#' dim(X)
#' @export
so_covariates <- function(data, controls, factors = NULL, top = c(20L, 15L)) {
  miss <- setdiff(c(controls, unname(factors)), names(data))
  if (length(miss)) stop("Columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  X <- as.matrix(as.data.frame(lapply(data[controls], function(x) suppressWarnings(as.numeric(x)))))
  colnames(X) <- controls
  top <- rep_len(top, length(factors))
  other <- c(sector = "Other_Sector", country = "Other_Cnt")
  for (j in seq_along(factors)) {
    v <- as.character(data[[factors[j]]])
    keep <- names(sort(table(v), decreasing = TRUE))[seq_len(top[j])]
    lab <- if (!is.null(names(factors)) && names(factors)[j] %in% names(other)) other[[names(factors)[j]]] else
      paste0("Other_", j)
    col <- ifelse(v %in% keep, v, lab)
    nm <- if (!is.null(names(factors)) && names(factors)[j] == "sector") "sec_col" else
      if (!is.null(names(factors)) && names(factors)[j] == "country") "cnt_col" else paste0("f", j, "_col")
    df <- stats::setNames(data.frame(col, stringsAsFactors = FALSE), nm)
    M <- stats::model.matrix(stats::as.formula(paste("~", nm, "- 1")), data = df)[, -1, drop = FALSE]
    X <- cbind(X, M)
  }
  colnames(X) <- make.names(colnames(X), unique = TRUE)
  X[is.na(X)] <- 0
  storage.mode(X) <- "double"
  X
}

#' Nuisance learners for configuration effects
#'
#' `so_learner_ranger()` uses random forests from 'ranger' for outcome regressions
#' and treatment probabilities (the default of [so_ate()], with the settings of
#' the WBES strategy-index series). `so_learner_lm()` uses linear regression and
#' logistic regression and needs no extra package.
#'
#' @param num.trees,max.depth,min.node.size,seed,num.threads Passed to
#'   [ranger::ranger()]. Defaults 100, 4, 5, 42 and 1 (single-threaded, so that
#'   results are reproducible). `max.depth = 0` grows unrestricted trees.
#' @param mtry Number of covariate columns considered at each split. `NULL`
#'   (default) keeps the 'ranger' default, the rounded-down square root of the
#'   number of columns, so that earlier results are unchanged. A positive
#'   integer (capped at the number of columns) or a function of the number of
#'   columns, for example `function(p) max(1, floor(p / 3))`. With many dummy
#'   columns (sector, country, year) the default considers few substantive
#'   covariates per split, and forests under-fit; a larger `mtry` is then
#'   advisable, notably for joint AIPW where propensities are clipped.
#' @return An object of class `"so_learner"`.
#' @examples
#' so_learner_lm()
#' so_learner_ranger(mtry = function(p) max(1, floor(p / 3)))
#' @export
so_learner_ranger <- function(num.trees = 100L, max.depth = 4L, min.node.size = 5L,
                              seed = 42L, num.threads = 1L, mtry = NULL) {
  if (!is.null(mtry) && !is.function(mtry) &&
      !(is.numeric(mtry) && length(mtry) == 1 && is.finite(mtry) && mtry >= 1 && mtry == round(mtry)))
    stop("`mtry` must be NULL, a positive integer or a function of the number of columns.", call. = FALSE)
  structure(list(type = "ranger", num.trees = num.trees, max.depth = max.depth,
                 min.node.size = min.node.size, seed = seed, num.threads = num.threads, mtry = mtry),
            class = "so_learner")
}

## mtry for a design with p columns: NULL keeps ranger's default (learners stored
## before 0.1.1 have no mtry element, so they also get the default)
.ranger_mtry <- function(learner, p) {
  m <- learner$mtry
  if (is.null(m)) return(NULL)
  if (is.function(m)) m <- m(p)
  as.integer(max(1, min(p, round(m))))
}

#' @rdname so_learner_ranger
#' @export
so_learner_lm <- function() structure(list(type = "lm"), class = "so_learner")

#' @rdname so_learner_ranger
#' @param learners For `so_learner_stack()`: a list of learners to combine.
#'   Default: linear/logistic regression and a random forest with 300
#'   unrestricted trees.
#' @param folds Inner cross-validation folds for the stacking weights. Default 3.
#' @param step Grid step of the stacking weights on the simplex. Default 0.05.
#' @param seed_inner Seed of the inner folds. Default 1.
#' @details `so_learner_stack()` combines several learners with convex weights
#'   chosen by inner cross-validation on each training fold: mean squared error
#'   for outcome models, Brier score for propensity scores. It is slower (the
#'   base learners are fitted `folds + 1` times) but protects against choosing a
#'   learner whose bias the Monte Carlo study shows (for example shallow forests
#'   under smooth confounding, or linear models under nonlinear confounding).
#' @export
so_learner_stack <- function(learners = list(so_learner_lm(), so_learner_ranger(num.trees = 300L, max.depth = 0L)),
                             folds = 3L, step = 0.05, seed_inner = 1L) {
  if (!is.list(learners) || length(learners) < 2 || !all(vapply(learners, inherits, TRUE, "so_learner")))
    stop("`learners` must be a list of at least two so_learner objects.", call. = FALSE)
  if (any(vapply(learners, function(l) l$type == "stack", TRUE))) stop("Stacks cannot be nested.", call. = FALSE)
  structure(list(type = "stack", learners = learners, folds = folds, step = step, seed_inner = seed_inner),
            class = "so_learner")
}

## convex weights on a simplex grid
.simplex_grid <- function(K, step) {
  g <- seq(0, 1, by = step)
  G <- as.matrix(expand.grid(rep(list(g), K - 1)))
  G <- G[rowSums(G) <= 1 + 1e-9, , drop = FALSE]
  cbind(G, 1 - rowSums(G))
}

.stack_fit <- function(learner, X, y, Xnew, prob = FALSE) {
  L <- learner$learners; K <- length(L)
  fitter <- function(l, Xa, ya, Xb) if (prob) .fit_prob(l, Xa, ya, Xb) else .fit_reg(l, Xa, ya, Xb)
  n <- nrow(X)
  set.seed(learner$seed_inner)
  f <- sample(rep(seq_len(learner$folds), length.out = n))
  P <- matrix(NA_real_, n, K)
  for (k in seq_len(learner$folds)) {
    te <- which(f == k); tr <- which(f != k)
    if (prob && length(unique(y[tr])) < 2) { P[te, ] <- mean(y[tr]); next }
    for (j in seq_len(K)) P[te, j] <- fitter(L[[j]], X[tr, , drop = FALSE], y[tr], X[te, , drop = FALSE])
  }
  if (prob) P <- pmin(pmax(P, 1e-6), 1 - 1e-6)
  G <- .simplex_grid(K, learner$step)
  loss <- apply(G, 1, function(w) mean((y - drop(P %*% w))^2, na.rm = TRUE))
  w <- G[which.min(loss), ]
  pred <- vapply(seq_len(K), function(j) if (w[j] > 0) fitter(L[[j]], X, y, Xnew) else rep(0, nrow(Xnew)),
                 numeric(nrow(Xnew)))
  if (is.null(dim(pred))) pred <- matrix(pred, nrow = nrow(Xnew))
  drop(pred %*% w)
}

#' @export
print.so_learner <- function(x, ...) {
  if (x$type == "stack") {
    cat("<so_learner> stack of ", length(x$learners), " learners (", paste(vapply(x$learners, `[[`, "", "type"),
        collapse = ", "), "); weights by ", x$folds, "-fold inner cross-validation\n", sep = "")
    return(invisible(x))
  }
  cat("<so_learner> ", x$type, if (x$type == "ranger")
    sprintf(" (%d trees, max depth %d, min node %d, mtry %s, seed %s)", x$num.trees, x$max.depth,
            x$min.node.size, if (is.null(x$mtry)) "default" else if (is.function(x$mtry)) "function" else x$mtry,
            x$seed), "\n", sep = "")
  invisible(x)
}

.fit_reg <- function(learner, X, y, Xnew) {
  if (learner$type == "stack") return(.stack_fit(learner, X, y, Xnew, prob = FALSE))
  if (learner$type == "ranger") {
    .need("ranger", "for so_learner_ranger()")
    f <- ranger::ranger(x = X, y = y, num.trees = learner$num.trees, max.depth = learner$max.depth,
                        min.node.size = learner$min.node.size, seed = learner$seed,
                        num.threads = learner$num.threads, mtry = .ranger_mtry(learner, ncol(X)))
    stats::predict(f, data = as.data.frame(Xnew))$predictions
  } else {
    d <- as.data.frame(X); d$.y <- y
    f <- stats::lm(.y ~ ., data = d)
    suppressWarnings(stats::predict(f, newdata = as.data.frame(Xnew)))
  }
}
.fit_prob <- function(learner, X, t, Xnew) {
  if (learner$type == "stack") return(.stack_fit(learner, X, t, Xnew, prob = TRUE))
  if (learner$type == "ranger") {
    .need("ranger", "for so_learner_ranger()")
    f <- ranger::ranger(x = X, y = factor(t, levels = c(0, 1)), num.trees = learner$num.trees,
                        max.depth = learner$max.depth, min.node.size = learner$min.node.size,
                        seed = learner$seed, num.threads = learner$num.threads, probability = TRUE,
                        mtry = .ranger_mtry(learner, ncol(X)))
    stats::predict(f, data = as.data.frame(Xnew))$predictions[, "1"]
  } else .fit_logit(X, t, Xnew)
}
.fit_logit <- function(X, t, Xnew) {
  if (is.null(colnames(X))) colnames(X) <- colnames(Xnew) <- paste0("x", seq_len(ncol(X)))
  d <- as.data.frame(cbind(T = t, X))
  f <- suppressWarnings(stats::glm(T ~ ., data = d, family = stats::binomial(link = "logit")))
  suppressWarnings(stats::predict(f, newdata = as.data.frame(Xnew), type = "response"))
}

## Clipping-aware correction of AIPW influence values (linear outcome models).
## The AIPW score is orthogonal to outcome-model errors only when the propensity is not
## clipped; where it is, the error of the fitted outcome model enters the estimate to first
## order: d theta = a' (b_hat - b) with a = mean_i W_i (1 - D_i / e_clip_i) x_i, where D_i
## indicates the firms whose outcome the model predicts in the residual term. For OLS,
## b_hat - b = (sum_{fit} x x')^{-1} sum_{fit} x_j r_j, so firm j (used to fit the model) adds
## n a' G^{-1} x_j r_j to its weighted influence value W_j psi_j. Returns that vector (zeros
## for firms not used to fit the model). `X`: covariates (no intercept); `fit`: logical, firms
## that fit the model; `r`: their out-of-fold residuals; `wgt`: W_i (1 - D_i / e_clip_i).
.clip_correction <- function(X, fit, r, wgt) {
  n <- nrow(X); out <- numeric(n)
  ok <- fit & !is.na(r)
  if (sum(ok) < 2 || all(abs(wgt) < 1e-12)) return(out)
  Xt <- cbind(1, X)
  q <- qr(Xt[ok, , drop = FALSE]); keep <- q$pivot[seq_len(q$rank)]
  Xk <- Xt[, keep, drop = FALSE]
  a <- colSums(wgt * Xk) / n
  v <- tryCatch(solve(crossprod(Xk[ok, , drop = FALSE]), a), error = function(e) NULL)
  if (is.null(v)) return(out)
  out[ok] <- n * drop(Xk[ok, , drop = FALSE] %*% v) * r[ok]
  out
}

## Cross-fit-exact version (0.1.0.9000). With cross-fitting, the outcome model of a group is
## refitted in every fold: the model of fold f is fitted on the group's firms in the training
## folds (`fit`) and predicts the firms of the test fold (`test`), whose scores have derivative
## `wgt_i` (= W_i (1 - D_i / e_clip_i)) with respect to the prediction. To first order, the
## error of that model moves the estimate by (1/n) a_f' (b_f - b), a_f = sum_{i in test_f}
## wgt_i x_i, and b_f - b = G_f^{-1} sum_{j in fit_f} x_j e_j. Firm j therefore adds
## sum_f a_f' G_f^{-1} x_j r_jf to its weighted influence value W_j psi_j, over the folds whose
## model it fits, with G_f the Gram matrix of that fit (columns kept as lm() keeps them: same
## pivoted QR and tolerance) and r_jf the firm's in-sample residual in it. The terms sum to zero
## within each fit (normal equations). `parts`: list of list(fit = , test = ) row indices.
.clip_correction_cf <- function(X, Y, parts, wgt) {
  n <- nrow(X); out <- numeric(n)
  Xt <- cbind(1, X)
  wgt[is.na(wgt)] <- 0
  for (p in parts) {
    fi <- p$fit; te <- p$test
    if (length(fi) < 2 || !length(te)) next
    a <- colSums(wgt[te] * Xt[te, , drop = FALSE])
    if (all(abs(a) < 1e-12)) next
    q <- qr(Xt[fi, , drop = FALSE], tol = 1e-07)
    keep <- q$pivot[seq_len(q$rank)]
    Xk <- Xt[fi, keep, drop = FALSE]
    r <- qr.resid(q, Y[fi])
    v <- tryCatch(solve(crossprod(Xk), a[keep]), error = function(e) NULL)
    if (is.null(v)) next
    out[fi] <- out[fi] + drop(Xk %*% v) * r
  }
  out
}

## clip_se argument: FALSE (no term), TRUE or "crossfit" (cross-fit-exact term), "full" (the
## 0.0.0.9010 approximation with one full-sample Gram matrix and out-of-fold residuals)
.clip_mode <- function(clip_se) {
  if (isFALSE(clip_se) || is.null(clip_se)) return("none")
  if (isTRUE(clip_se)) return("crossfit")
  if (is.character(clip_se) && length(clip_se) == 1L && clip_se %in% c("crossfit", "full", "none")) return(clip_se)
  stop("`clip_se` must be FALSE, TRUE, \"crossfit\" or \"full\".", call. = FALSE)
}

## Crump et al. (2009) trimming: keep firms whose propensity lies in [trim, 1 - trim]
.trim_keep <- function(e, trim) {
  if (is.null(trim)) return(rep(TRUE, length(e)))
  is.na(e) | (e >= trim & e <= 1 - trim)
}

## k-fold split; set.seed(seed) as in the series (makes results reproducible)
.kfolds <- function(n, k, seed) {
  if (!is.null(seed)) set.seed(seed)
  f <- sample(rep(seq_len(k), length.out = n))
  lapply(seq_len(k), function(i) list(train = which(f != i), test = which(f == i)))
}

## One arm versus the baseline: cross-fitted AIPW (dr) or partialling-out (dml)
.ate_one <- function(data, cfg_col, outcome, arm, baseline, method, weights, controls, factors,
                     top, folds, clip, seed, learner, ps_dr, id, trim = NULL, clip_se = FALSE) {
  na <- list(est = c(ATE = NA_real_, SE = NA_real_, tstat = NA_real_, n = NA_real_, SE_design = NA_real_,
                     clipped = NA_real_), psi = NULL)
  cfg <- as.character(data[[cfg_col]])
  sub <- data[!is.na(cfg) & cfg %in% c(arm, baseline), , drop = FALSE]
  if (nrow(sub) == 0) return(na)
  sub <- sub[!is.na(sub[[outcome]]), , drop = FALSE]
  if (nrow(sub) < 10) return(na)
  Y <- as.numeric(sub[[outcome]])
  T <- as.integer(as.character(sub[[cfg_col]]) == arm)
  W <- as.numeric(sub[[weights]]); W <- W / mean(W)
  X <- so_covariates(sub, controls, factors, top)
  n <- nrow(sub)
  fl <- .kfolds(n, folds, seed)
  e_all <- rep(NA_real_, n)   # cross-fitted (unclipped) propensity, for trimming
  if (method == "dr") {
    sc <- numeric(n); r_out <- rep(NA_real_, n); e_cl <- rep(NA_real_, n)
    parts1 <- parts0 <- list()   # fold fits of the outcome models (for the cross-fit clipping term)
    for (f in fl) {
      tr <- f$train; te <- f$test
      if (length(unique(T[tr])) < 2) { sc[te] <- Y[te] - mean(Y[tr]); next }
      i0 <- tr[T[tr] == 0]; i1 <- tr[T[tr] == 1]
      if (length(i0) < 2 || length(i1) < 2) { sc[te] <- 0; next }
      parts1[[length(parts1) + 1]] <- list(fit = i1, test = te)
      parts0[[length(parts0) + 1]] <- list(fit = i0, test = te)
      Xte <- X[te, , drop = FALSE]
      mu0 <- .fit_reg(learner, X[i0, , drop = FALSE], Y[i0], Xte)
      mu1 <- .fit_reg(learner, X[i1, , drop = FALSE], Y[i1], Xte)
      e <- if (ps_dr == "glm") .fit_logit(X[tr, , drop = FALSE], T[tr], Xte) else
        .fit_prob(learner, X[tr, , drop = FALSE], T[tr], Xte)
      e_all[te] <- e
      e <- pmin(pmax(e, clip), 1 - clip)
      e_cl[te] <- e
      r_out[te] <- ifelse(T[te] == 1, Y[te] - mu1, Y[te] - mu0)   # out-of-fold residual of the own-group model
      sc[te] <- (mu1 - mu0) + T[te] * (Y[te] - mu1) / e - (1 - T[te]) * (Y[te] - mu0) / (1 - e)
    }
    clipped <- mean(!is.na(e_all) & (e_all < clip | e_all > 1 - clip))
    keep <- .trim_keep(e_all, trim)
    ## clipping-aware influence values (linear outcome models, no trimming): the AIPW score is
    ## not orthogonal to the outcome-model error where the propensity is clipped
    cr <- numeric(n)
    mode <- .clip_mode(clip_se)
    if (mode != "none" && learner$type == "lm" && all(keep) && clipped > 0) {
      ok <- !is.na(e_cl)
      g1 <- ifelse(ok, W * (1 - T / e_cl), 0); g0 <- ifelse(ok, W * (1 - (1 - T) / (1 - e_cl)), 0)
      cr <- if (mode == "full")
        .clip_correction(X, T == 1 & ok, r_out, g1) - .clip_correction(X, T == 0 & ok, r_out, g0) else
        .clip_correction_cf(X, Y, parts1, g1) - .clip_correction_cf(X, Y, parts0, g0)
    }
    if (!all(keep)) { sc <- sc[keep]; W <- W[keep] / mean(W[keep]); sub <- sub[keep, , drop = FALSE]; n <- sum(keep); cr <- cr[keep] }
    ate <- stats::weighted.mean(sc, W)
    psi <- sc - ate + cr / W
    se <- sqrt(stats::weighted.mean(psi^2, W) / n)
  } else {
    yr <- tr_ <- numeric(n)
    for (f in fl) {
      tr <- f$train; te <- f$test
      Xte <- X[te, , drop = FALSE]
      yr[te] <- Y[te] - .fit_reg(learner, X[tr, , drop = FALSE], Y[tr], Xte)
      if (length(unique(T[tr])) < 2) { tr_[te] <- T[te] - mean(T[tr]); next }
      e <- .fit_prob(learner, X[tr, , drop = FALSE], T[tr], Xte)
      e_all[te] <- e
      e <- pmin(pmax(e, clip), 1 - clip)
      tr_[te] <- T[te] - e
    }
    clipped <- mean(!is.na(e_all) & (e_all < clip | e_all > 1 - clip))
    keep <- .trim_keep(e_all, trim)
    if (!all(keep)) {
      yr <- yr[keep]; tr_ <- tr_[keep]; W <- W[keep] / mean(W[keep]); sub <- sub[keep, , drop = FALSE]; n <- sum(keep)
    }
    den <- stats::weighted.mean(tr_^2, W)
    if (abs(den) < 1e-10) return(na)
    ate <- stats::weighted.mean(yr * tr_, W) / den
    psi <- (yr * tr_ - ate * tr_^2) / den
    se <- sqrt(stats::weighted.mean(psi^2, W) / n)
  }
  ## design-based (linearisation) SE of the weighted moment: uses W^2 instead of W
  se_d <- sqrt(mean(W^2 * psi^2) / n)
  list(est = c(ATE = ate, SE = se, tstat = if (!is.na(se) && se > 0) ate / se else NA_real_, n = n,
               SE_design = se_d, clipped = clipped),
       psi = data.frame(id = sub[[id]], W = W, n = n, psi = psi))
}

#' Causal effects of orientation configurations
#'
#' Estimates the average effect of each configuration (arm) relative to a
#' baseline configuration, separately for each arm on the two-arm subsample, with
#' cross-fitting:
#' * `"dr"`: augmented inverse-probability weighting (doubly robust). Outcome
#'   models from `learner`, fitted on baseline and arm firms separately; the
#'   propensity score from a logistic regression (`ps_dr = "glm"`, as in the
#'   series) or from `learner`; clipped to `[clip, 1 - clip]`.
#' * `"dml"`: double machine learning, partialling out: outcome and treatment
#'   residualised on the covariates, effect from the weighted residual-on-residual
#'   moment.
#'
#' Survey weights enter the moments (normalised to mean 1 within the subsample);
#' standard errors come from the firm-level influence values, which are stored for
#' [so_contrast_test()]. `SE` follows the WBES strategy-index series,
#' `sqrt(mean(W psi^2) / n)`; `SE_design`, `sqrt(mean(W^2 psi^2) / n)`, is the
#' linearisation variance of the weighted moment and is larger when weights vary
#' (by about the Kish design effect). With `"dml"` and heterogeneous effects the
#' estimand is an overlap-weighted average effect, not the average effect.
#'
#' @param data A data frame with the configuration column (see [so_build()]).
#' @param spec An [so_index()] specification.
#' @param outcomes Outcome columns.
#' @param method `"dr"` or `"dml"`.
#' @param panel `"primary"` (default; baseline and arms of `spec$design`, or the
#'   no-component configuration against all others) or `"interaction"` (the
#'   design's interaction panel, for example firms with an account in FIVI).
#' @param baseline,arms Override the panel's baseline and arms.
#' @param weights Weight column. Default `"w"`.
#' @param controls,factors,top Covariates, see [so_covariates()]. Defaults from
#'   `spec$settings` (the legacy studies: four firm controls, top-20 sectors and
#'   top-15 countries).
#' @param folds Number of cross-fitting folds. Default 3.
#' @param clip Propensity-score clipping bound. Default 0.05. Where the propensity is
#'   clipped, the AIPW score is no longer orthogonal to the error of the outcome models,
#'   so the influence-value standard errors can be wrong in either direction. The results
#'   report the share of clipped firms (`clipped`); when it is large, check the standard
#'   errors with [so_bootstrap()] (survey bootstrap) or use trimming or [so_ate_joint()].
#' @param clip_se Experimental: add the first-order term that clipping adds for linear
#'   outcome models (`so_learner_lm()`, no trimming) to the influence values. `FALSE`
#'   (default): no term. `TRUE` or `"crossfit"`: the cross-fit-exact term, which follows
#'   the cross-fitting exactly (in every fold, the outcome model's own Gram matrix and
#'   in-sample residuals; the term sums to zero within each fit). `"full"`: the
#'   approximation of version 0.0.0.9010 (one full-sample Gram matrix, out-of-fold
#'   residuals), kept for comparison. The term restores calibration in simulations with
#'   few covariates and a correct outcome model; with many factor controls and small
#'   treated groups check it against [so_bootstrap()] with `cluster`.
#' @param seed Seed for the fold split, set with [set.seed()] before each arm and
#'   outcome (as in the series). Default 42; `NULL` leaves the random number
#'   generator untouched.
#' @param learner An [so_learner_ranger()] or [so_learner_lm()] object.
#' @param ps_dr Propensity model for `"dr"`: `"glm"` (default) or `"learner"`.
#' @param id Firm identifier column, used to align influence values across arms.
#'   Created from row numbers if absent. Default `"firm_id"`.
#' @param label Optional sample label stored in the result.
#' @param trim Optional trimming bound (for example 0.1): firms whose cross-fitted
#'   propensity score lies outside `[trim, 1 - trim]` are dropped before the effect
#'   is averaged (Crump, Hotz, Imbens and Mitnik, 2009), so the estimate refers to
#'   the population with overlap. Default `NULL` (no trimming; the propensity is
#'   only clipped, as in the series). `n` reports the firms kept.
#' @param cluster Optional cluster column (for example `"survey"`). When given,
#'   cluster-robust standard errors `SE_cluster` are added with
#'   [so_cluster_se()]; the recommended standard errors for WBES data, where firms
#'   are sampled survey by survey. Default `NULL` (results as without the
#'   argument).
#' @return An object of class `"so_ate"`: `results` (one row per arm and outcome:
#'   `ATE`, `SE`, `tstat`, `n`, `SE_design`, `clipped` (share of the two-configuration
#'   sample whose cross-fitted propensity lies outside `[clip, 1 - clip]`), and
#'   `SE_cluster` when `cluster` is given), `psi` (influence values by outcome and arm),
#'   and the settings used.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' d <- d[!is.na(d$FIN), ]
#' fit <- so_ate(d, spec, "lnSales_usd", method = "dml", weights = "wt_rs",
#'               controls = c("nyearsOper", "l1", "femOwner"),
#'               factors = c(sector = "sector_MS", country = "CNTname"), top = c(3, 12),
#'               learner = so_learner_lm())
#' fit
#' @export
so_ate <- function(data, spec, outcomes, method = c("dr", "dml"), panel = c("primary", "interaction"),
                   baseline = NULL, arms = NULL, weights = "w", controls = NULL, factors = NULL,
                   top = NULL, folds = 3L, clip = 0.05, seed = 42L, learner = so_learner_ranger(),
                   ps_dr = c("glm", "learner"), id = "firm_id", label = "", trim = NULL, cluster = NULL,
                   clip_se = FALSE) {
  method <- match.arg(method); panel <- match.arg(panel); ps_dr <- match.arg(ps_dr)
  stopifnot(inherits(spec, "so_index"), inherits(learner, "so_learner"))
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  st <- spec$settings
  if (is.null(controls)) controls <- st$controls
  if (is.null(factors) && !is.null(st$sector))
    factors <- c(sector = st$sector, country = st$country)
  if (is.null(top)) top <- c(if (is.null(st$top_sectors)) 20L else st$top_sectors,
                             if (is.null(st$top_countries)) 15L else st$top_countries)
  if (is.null(controls)) stop("Give `controls`.", call. = FALSE)
  des <- spec$design
  if (panel == "interaction") {
    if (is.null(des$interaction)) stop("The design has no interaction panel.", call. = FALSE)
    if (is.null(baseline)) baseline <- des$interaction$baseline
    if (is.null(arms)) arms <- des$interaction$arms
  }
  if (is.null(baseline)) baseline <- if (!is.null(des)) des$baseline else spec$configurations[1]
  if (is.null(arms)) arms <- if (!is.null(des) && panel == "primary") des$arms else
    setdiff(spec$configurations, baseline)
  if (!id %in% names(data)) data[[id]] <- seq_len(nrow(data))
  miss <- setdiff(c(outcomes, weights, cluster), names(data))
  if (length(miss)) stop("Columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  if (panel == "interaction")
    data <- data[as.character(data[[spec$name]]) %in% c(baseline, arms), , drop = FALSE]
  res <- list(); psi <- list()
  for (o in outcomes) for (a in arms) {
    r <- .ate_one(data, spec$name, o, a, baseline, method, weights, controls, factors, top,
                  folds, clip, seed, learner, ps_dr, id, trim, clip_se)
    res[[length(res) + 1]] <- data.frame(configuration = a, outcome = o, ATE = r$est[["ATE"]],
                                         SE = r$est[["SE"]], tstat = r$est[["tstat"]],
                                         n = r$est[["n"]], SE_design = r$est[["SE_design"]],
                                         clipped = r$est[["clipped"]], stringsAsFactors = FALSE)
    psi[[paste(o, a, sep = "|")]] <- r$psi
  }
  out <- do.call(rbind, res)
  names(out)[1] <- spec$name
  fit <- structure(list(results = out, psi = psi, method = method, panel = panel, baseline = baseline,
                        arms = arms, outcomes = outcomes, spec = spec, label = label,
                        settings = list(weights = weights, controls = controls, factors = factors, top = top,
                                        folds = folds, clip = clip, seed = seed, learner = learner,
                                        ps_dr = ps_dr, trim = trim)),
                   class = "so_ate")
  if (!is.null(cluster)) fit <- so_cluster_se(fit, data, cluster, id)
  fit
}

#' @export
print.so_ate <- function(x, digits = 3, ...) {
  cat("<so_ate> ", toupper(x$method), " effects vs ", x$baseline, " (", x$panel, " panel",
      if (nzchar(x$label)) paste0(", ", x$label), ")\n", sep = "")
  r <- x$results
  r$stars <- so_stars(r$tstat)
  print(format(r, digits = digits), row.names = FALSE)
  invisible(x)
}

#' Significance stars
#'
#' @param tstat Numeric vector of t (or z) statistics.
#' @return Character vector: `"***"` for `|t| >= 2.576`, `"**"` for 1.960, `"*"`
#'   for 1.645, `""` otherwise or when `NA`.
#' @examples
#' so_stars(c(3, 2, 1.7, 0.5, NA))
#' @export
so_stars <- function(tstat) {
  a <- abs(tstat)
  ifelse(is.na(a), "", ifelse(a >= 2.576, "***", ifelse(a >= 1.960, "**", ifelse(a >= 1.645, "*", ""))))
}

#' Tests of contrasts, heterogeneity and agreement of configuration effects
#'
#' `so_contrast_test()` tests a linear contrast of configuration effects (for
#' example superadditivity) estimated by [so_ate()]. Because the arm-specific
#' estimators share the baseline firms, its standard error is built from the
#' firm-level influence values: `phi_i = sum_s c_s sqrt(W_is) psi_is / n_s` and
#' `SE = sqrt(sum_i phi_i^2)`, which reduces to the arm-level standard error for a
#' single arm. `SE_design` replaces `sqrt(W)` by `W` (linearisation of the weighted
#' mean, inflating the variance by the Kish design effect); `SE_indep` ignores the
#' covariance between arms. When the fit carries clusters (argument `cluster` of
#' [so_ate()], or [so_cluster_se()]), `SE_cluster` sums the `W psi / n` terms
#' within clusters before squaring, `SE_cluster = sqrt(sum_g (sum_{i in g}
#' sum_s c_s W_is psi_is / n_s)^2)`.
#'
#' @param fit An [so_ate()] result.
#' @param contrast An [so_contrast()] object; its baseline must be the baseline
#'   of `fit`.
#' @param outcomes Outcomes to test. Default: all outcomes of `fit`.
#' @param name Contrast name stored in the result.
#' @return `so_contrast_test()`: data frame with `Contrast`, `Estimator`,
#'   `Sample`, `outcome`, `ATE_joint` (effect of the positively weighted
#'   configuration), `Sum_single` (minus the weighted sum of the others),
#'   `Surplus` (the contrast), `SE`, `z`, `p`, `SE_design`, `z_design`,
#'   `SE_indep`, `sig`; and `SE_cluster`, `z_cluster` when the fit carries
#'   clusters.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' d <- d[!is.na(d$FIN), ]
#' args <- list(d, spec, c("lnSales_usd", "sales_growth"), weights = "wt_rs",
#'              controls = c("nyearsOper", "l1", "femOwner"),
#'              factors = c(sector = "sector_MS", country = "CNTname"), top = c(3, 12),
#'              learner = so_learner_lm())
#' dr <- do.call(so_ate, c(args, method = "dr"))
#' dml <- do.call(so_ate, c(args, method = "dml"))
#' so_contrast_test(dml, so_contrast_superadditivity(3))
#' so_agreement(dr, dml)
#' @export
so_contrast_test <- function(fit, contrast, outcomes = fit$outcomes, name = "") {
  stopifnot(inherits(fit, "so_ate"), inherits(contrast, "so_contrast"))
  if (!identical(contrast$baseline, fit$baseline))
    stop("The contrast's baseline (", contrast$baseline, ") differs from the fit's (", fit$baseline, ").",
         call. = FALSE)
  cf <- contrast$coef
  if (!all(names(cf) %in% fit$arms)) stop("The fit does not contain all arms of the contrast.", call. = FALSE)
  nm <- fit$spec$name
  do.call(rbind, lapply(outcomes, function(o) {
    r <- fit$results[fit$results$outcome == o, ]
    ate <- stats::setNames(r$ATE, r[[nm]]); se <- stats::setNames(r$SE, r[[nm]])
    pieces <- lapply(names(cf), function(s) {
      p <- fit$psi[[paste(o, s, sep = "|")]]
      if (is.null(p)) return(NULL)
      data.frame(id = p$id, phi = cf[[s]] * sqrt(p$W) * p$psi / p$n, phiD = cf[[s]] * p$W * p$psi / p$n)
    })
    P <- do.call(rbind, pieces)
    L <- sum(cf * ate[names(cf)])
    if (is.null(P) || !nrow(P) || is.na(L)) {
      se_if <- se_d <- NA_real_
    } else {
      se_if <- sqrt(sum(tapply(P$phi, P$id, sum)^2))
      se_d <- sqrt(sum(tapply(P$phiD, P$id, sum)^2))
    }
    joint <- names(cf)[cf > 0]
    out <- data.frame(Contrast = name, Estimator = toupper(fit$method), Sample = fit$label, outcome = o,
                      ATE_joint = sum(ate[joint] * cf[joint]),
                      Sum_single = -sum(cf[cf < 0] * ate[names(cf)[cf < 0]]),
                      Surplus = L, SE = se_if, z = L / se_if, p = 2 * stats::pnorm(-abs(L / se_if)),
                      SE_design = se_d, z_design = L / se_d, SE_indep = sqrt(sum(se[names(cf)]^2)),
                      sig = so_stars(L / se_if), stringsAsFactors = FALSE)
    if (!is.null(fit$cluster)) {
      se_c <- if (is.na(se_d)) NA_real_ else .se_cluster(P$phiD, fit$cluster[as.character(P$id)])
      out$SE_cluster <- se_c; out$z_cluster <- L / se_c
    }
    out
  }))
}

#' @rdname so_contrast_test
#' @param fit_a,fit_b Two [so_ate()] results on different samples (for example
#'   Europe and MENA and Central Asia) with the same method and arms.
#' @return `so_heterogeneity()`: data frame with `ATE_a`, `ATE_b`, `Diff`,
#'   `SE_diff = sqrt(SE_a^2 + SE_b^2)`, `z_het`, `p_het`, `sig_het`.
#' @export
so_heterogeneity <- function(fit_a, fit_b) {
  nm <- fit_a$spec$name
  a <- fit_a$results; b <- fit_b$results
  k <- match(paste(a[[nm]], a$outcome), paste(b[[nm]], b$outcome))
  out <- data.frame(a[[nm]], outcome = a$outcome, ATE_a = a$ATE, ATE_b = b$ATE[k],
                    stringsAsFactors = FALSE)
  names(out)[1] <- nm
  out$Diff <- out$ATE_a - out$ATE_b
  out$SE_diff <- sqrt(a$SE^2 + b$SE[k]^2)
  out$z_het <- out$Diff / out$SE_diff
  out$p_het <- 2 * stats::pnorm(-abs(out$z_het))
  out$sig_het <- so_stars(out$z_het)
  attr(out, "samples") <- c(fit_a$label, fit_b$label)
  out
}

#' @rdname so_contrast_test
#' @param dr,dml [so_ate()] results with the two estimators on the same sample.
#' @return `so_agreement()`: list with `sign_agreement` (percentage of arm-outcome
#'   pairs with the same sign), `correlation` of the two sets of effects, and the
#'   paired `table`.
#' @export
so_agreement <- function(dr, dml) {
  nm <- dr$spec$name
  a <- dr$results; b <- dml$results
  k <- match(paste(a[[nm]], a$outcome), paste(b[[nm]], b$outcome))
  tab <- data.frame(a[[nm]], outcome = a$outcome, DR = a$ATE, DML = b$ATE[k], stringsAsFactors = FALSE)
  names(tab)[1] <- nm
  tab$agree <- sign(tab$DR) == sign(tab$DML)
  list(sign_agreement = 100 * mean(tab$agree, na.rm = TRUE),
       correlation = stats::cor(tab$DR, tab$DML, use = "complete.obs"), table = tab)
}

#' E-values for configuration effects
#'
#' Sensitivity of each effect to unmeasured confounding (VanderWeele and Ding,
#' 2017): the minimum strength of association, on the risk-ratio scale, that a
#' confounder would need with both the configuration and the outcome to explain
#' the effect away. Binary outcomes: `RR = (p0 + ATE) / p0` with `p0` the weighted
#' mean in the baseline configuration (`NA` when `p0 + ATE <= 0`). Continuous
#' outcomes: `RR = exp(0.91 ATE / SD(Y))`, with `SD(Y)` the weighted standard
#' deviation in `data`. `E = RR + sqrt(RR (RR - 1))` after inverting `RR < 1`;
#' `E_CI` uses the confidence limit closest to the null (1 when the interval
#' includes 0).
#'
#' @param fit An [so_ate()] result.
#' @param data The sample used for `fit` (for `p0` and `SD(Y)`).
#' @param binary Binary outcomes of `fit`. Default: outcomes whose values are 0/1.
#' @param continuous Continuous outcomes. Default: none.
#' @param weights Weight column. Default: the weights of `fit`.
#' @return Data frame with `Estimator`, `Sample`, `outcome`, configuration, `ATE`,
#'   `SE`, `p0` (`SD(Y)` for continuous outcomes), `RR`, `E`, `E_CI`.
#' @references VanderWeele, T. J. and Ding, P. (2017). Sensitivity analysis in
#'   observational research: introducing the E-value. *Annals of Internal Medicine*,
#'   167(4), 268-274. \doi{10.7326/M16-2607}
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' d <- d[!is.na(d$FIN) & !is.na(d$product_innov), ]
#' fit <- so_ate(d, spec, c("product_innov", "lnSales_usd"), method = "dml",
#'               weights = "wt_rs", controls = c("nyearsOper", "l1"),
#'               factors = c(country = "CNTname"), top = 12, learner = so_learner_lm())
#' so_evalue(fit, d, binary = "product_innov", continuous = "lnSales_usd")
#' @export
so_evalue <- function(fit, data, binary = NULL, continuous = NULL, weights = fit$settings$weights) {
  nm <- fit$spec$name
  if (is.null(binary) && is.null(continuous))
    binary <- fit$outcomes[vapply(fit$outcomes, function(o) all(stats::na.omit(data[[o]]) %in% c(0, 1)), TRUE)]
  e_of <- function(rr) { rr <- ifelse(rr < 1, 1 / rr, rr); rr + sqrt(rr * (rr - 1)) }
  w <- as.numeric(data[[weights]])
  out <- list()
  for (o in continuous) {
    y <- as.numeric(data[[o]]); ok <- !is.na(y) & !is.na(w)
    sdY <- sqrt(sum(w[ok] * (y[ok] - stats::weighted.mean(y[ok], w[ok]))^2) / sum(w[ok]))
    r <- fit$results[fit$results$outcome == o, ]
    lim <- ifelse(r$ATE >= 0, r$ATE - 1.96 * r$SE, r$ATE + 1.96 * r$SE)
    RR <- exp(0.91 * r$ATE / sdY)
    out[[o]] <- data.frame(r[, c(nm, "outcome", "ATE", "SE")], p0 = sdY, RR = RR, E = e_of(RR),
                           E_CI = ifelse(sign(lim) != sign(r$ATE), 1, e_of(exp(0.91 * lim / sdY))))
  }
  for (o in binary) {
    base <- as.character(data[[nm]]) == fit$baseline
    p0 <- .wt_mean(as.numeric(data[[o]])[base], w[base])
    r <- fit$results[fit$results$outcome == o, ]
    RR <- ifelse(p0 + r$ATE > 0, (p0 + r$ATE) / p0, NA_real_)
    lim <- ifelse(r$ATE >= 0, r$ATE - 1.96 * r$SE, r$ATE + 1.96 * r$SE)
    E_CI <- ifelse(sign(lim) != sign(r$ATE), 1,
                   ifelse(p0 + lim > 0 & !is.na(RR), e_of((p0 + lim) / p0), NA_real_))
    out[[o]] <- data.frame(r[, c(nm, "outcome", "ATE", "SE")], p0 = p0, RR = RR, E = e_of(RR), E_CI = E_CI)
  }
  res <- do.call(rbind, out)
  res <- cbind(Estimator = toupper(fit$method), Sample = fit$label, res, stringsAsFactors = FALSE)
  rownames(res) <- NULL
  res
}
