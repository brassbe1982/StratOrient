#' Prepare a WBES Standardized-Dataset analysis sample
#'
#' One step from a treated file such as `ComprehData5` to an analysis sample:
#' survey identifiers ([wbes_prepare()]); firm-level imputation undone with the raw
#' file ([wbes_mask_imputed()]) or, without it, items not asked in a survey masked
#' ([wbes_mask_not_asked()]); raw items joined ([wbes_join_raw()], for example the
#' credit item `k8` and the population weight `wt`); standard outcomes
#' ([wbes_outcomes()]) and controls ([wbes_controls()]); the catalogue component
#' columns ([so_catalogue_prepare()]); and the analysis weight `w` and cluster
#' ([wbes_design()]).
#'
#' @param data A treated WBES data frame (for example read with
#'   [wbes_read_standardized()]).
#' @param raw Optional raw Standardized Dataset (data frame or path). Strongly
#'   recommended: without it, values imputed inside surveys that asked an item
#'   (refusals, "don't know") cannot be undone.
#' @param join Raw items to join. Default `c("k8", "wt")` (those present in `raw`).
#' @param weights Weighting scheme, see [wbes_design()]. Default `"country_equal"`.
#' @param winsor Quantiles for winsorising growth outcomes. Default `c(0.01, 0.99)`.
#' @param verbose Print the masking summaries. Default `TRUE`.
#' @return The analysis data frame, with attribute `"preparation"` (masking and
#'   join reports).
#' @examples
#' a <- wbes_analysis_sample(wbes_example, verbose = FALSE)
#' summary(a[, c("lnSales_usd", "sales_growth", "w")])
#' @export
wbes_analysis_sample <- function(data, raw = NULL, join = c("k8", "wt"), weights = "country_equal",
                                 winsor = c(0.01, 0.99), verbose = TRUE) {
  if (!all(c("iso3", "year") %in% names(data))) data <- wbes_prepare(data)
  rep <- list()
  if (!is.null(raw)) {
    if (is.character(raw)) raw <- wbes_read_standardized(raw, prepare = FALSE)
    rec <- names(.source_items(names(data)))
    rec <- rec[vapply(rec, function(v) all(.source_items(v)[[1]] %in% names(raw)), TRUE)]
    data <- wbes_mask_imputed(data, raw, vars = rec, verbose = verbose)
    rep$imputed <- attr(data, "imputed_report")
    join <- intersect(join, names(raw))
    if (length(join)) {
      data <- wbes_join_raw(data, raw, items = join)
      rep$join <- attr(data, "join_report")
      if ("k8" %in% join) data <- wbes_mask_not_asked(data, vars = "k8", verbose = FALSE)
    }
  } else {
    data <- wbes_mask_not_asked(data, verbose = verbose)
    rep$not_asked <- attr(data, "mask_report")
  }
  data <- wbes_outcomes(data, mask = FALSE, winsor = winsor)
  data <- wbes_controls(data)
  data <- so_catalogue_prepare(data)
  wscheme <- if (weights == "population" && !"wt" %in% names(data)) {
    warning("No raw weight `wt`: using country_equal weights.", call. = FALSE); "country_equal" } else weights
  data <- wbes_design(data, weights = wscheme)
  data$w <- data$.w
  attr(data, "preparation") <- rep
  data
}

#' Adoption of orientation configurations by group
#'
#' Weighted and unweighted shares of each configuration by group (for example by
#' survey year, region or income group), for trends and comparisons across
#' waves.
#'
#' @param data A data frame with the configuration column.
#' @param spec An [so_index()] specification.
#' @param by Grouping column(s). Default `"year"`.
#' @param weights Weight column. Default `"w"`; `NULL` for unweighted shares only.
#' @return Long data frame: the grouping columns, `configuration`, `label`, `n`,
#'   `share`, `wshare`, and the number of firms in the group.
#' @examples
#' spec <- so_catalogue_index("S-FIN")
#' d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
#' head(so_trends(d, spec, by = "wb_region"))
#' @export
so_trends <- function(data, spec, by = "year", weights = "w") {
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  x <- as.character(data[[spec$name]])
  ok <- !is.na(x)
  g <- do.call(paste, c(data[by], sep = "|"))
  w <- if (is.null(weights)) rep(1, nrow(data)) else as.numeric(data[[weights]])
  out <- do.call(rbind, lapply(sort(unique(g[ok])), function(k) {
    i <- ok & g == k
    n <- vapply(spec$configurations, function(cf) sum(x[i] == cf), 0)
    ws <- vapply(spec$configurations, function(cf) sum(w[i][x[i] == cf], na.rm = TRUE), 0)
    vals <- data[which(i)[1], by, drop = FALSE]
    cbind(vals[rep(1, length(n)), , drop = FALSE],
          data.frame(configuration = spec$configurations, label = unname(spec$labels), n = n,
                     share = n / sum(n), wshare = ws / sum(ws), firms = sum(n), stringsAsFactors = FALSE))
  }))
  rownames(out) <- NULL
  out
}

#' Overlap, balance and placebo diagnostics for configuration effects
#'
#' Checks that support the causal reading of [so_ate()]:
#' * `so_overlap()`: for each arm, a logistic propensity score (arm versus
#'   baseline, on the two-arm subsample, the covariates of [so_ate()]); reports its
#'   range, the share of firms outside `[clip, 1 - clip]` (whose weights are
#'   trimmed by the estimators) and the effective sample sizes of the
#'   inverse-probability weights;
#' * `so_balance()`: standardised mean differences of the covariates between arm
#'   and baseline, raw and after inverse-probability weighting (|SMD| below 0.1 is
#'   the usual benchmark);
#' * `so_placebo()`: effects on outcomes that the configuration cannot have
#'   caused (for example firm size at start-up); clearly non-zero placebo effects
#'   indicate remaining confounding.
#'
#' @param data A data frame with the configuration column.
#' @param spec An [so_index()] specification.
#' @param arms,baseline Arms and baseline. Defaults: those of `spec$design`, or
#'   the no-component configuration against all others.
#' @param controls,factors,top Covariates, as in [so_ate()] (defaults from
#'   `spec$settings`).
#' @param weights Weight column. Default `"w"`.
#' @param clip Clipping bound used by the estimators. Default 0.05.
#' @return `so_overlap()`: data frame, one row per arm: `n`, `n_arm`, propensity
#'   quantiles (`ps_min`, `ps_p05`, `ps_median`, `ps_p95`, `ps_max`),
#'   `share_clipped`, `ess_arm`, `ess_baseline` (effective sample sizes of the
#'   weighted groups).
#' @examples
#' s <- so_sim(n = 2000, seed = 4)
#' spec <- attr(s, "spec")
#' so_overlap(s, spec)
#' head(so_balance(s, spec, arm = "1_1_1"))
#' so_placebo(s, spec, "x3", method = "dr", arms = "1_1_1", learner = so_learner_lm(),
#'            controls = c("x1", "x2"))
#' @export
so_overlap <- function(data, spec, arms = NULL, baseline = NULL, controls = NULL, factors = NULL,
                       top = NULL, weights = "w", clip = 0.05) {
  a <- .diag_args(spec, arms, baseline, controls, factors, top)
  do.call(rbind, lapply(a$arms, function(arm) {
    p <- .ps_fit(data, spec, arm, a$baseline, a$controls, a$factors, a$top, weights)
    e <- p$e; T <- p$T; W <- p$W
    wt <- ifelse(T == 1, W / e, W / (1 - e))
    ess <- function(z) sum(z)^2 / sum(z^2)
    q <- stats::quantile(e, c(0, 0.05, 0.5, 0.95, 1), names = FALSE)
    data.frame(arm = arm, baseline = a$baseline, n = length(T), n_arm = sum(T), ps_min = q[1], ps_p05 = q[2],
               ps_median = q[3], ps_p95 = q[4], ps_max = q[5], share_clipped = mean(e < clip | e > 1 - clip),
               ess_arm = ess(wt[T == 1]), ess_baseline = ess(wt[T == 0]), stringsAsFactors = FALSE)
  }))
}

#' @rdname so_overlap
#' @param arm A single arm for `so_balance()`.
#' @return `so_balance()`: data frame with `covariate`, `mean_arm`,
#'   `mean_baseline`, `smd_raw`, `smd_weighted`.
#' @export
so_balance <- function(data, spec, arm, baseline = NULL, controls = NULL, factors = NULL, top = NULL,
                       weights = "w") {
  a <- .diag_args(spec, arm, baseline, controls, factors, top)
  p <- .ps_fit(data, spec, arm, a$baseline, a$controls, a$factors, a$top, weights)
  X <- p$X; T <- p$T; W <- p$W; e <- p$e
  ipw <- ifelse(T == 1, W / e, W / (1 - e))
  wm <- function(x, w) sum(w * x) / sum(w)
  wv <- function(x, w) { m <- wm(x, w); sum(w * (x - m)^2) / sum(w) }
  out <- do.call(rbind, lapply(colnames(X), function(v) {
    x <- X[, v]; s <- sqrt((wv(x[T == 1], W[T == 1]) + wv(x[T == 0], W[T == 0])) / 2)
    if (!is.finite(s) || s == 0) s <- NA_real_
    data.frame(covariate = v, mean_arm = wm(x[T == 1], W[T == 1]), mean_baseline = wm(x[T == 0], W[T == 0]),
               smd_raw = (wm(x[T == 1], W[T == 1]) - wm(x[T == 0], W[T == 0])) / s,
               smd_weighted = (wm(x[T == 1], ipw[T == 1]) - wm(x[T == 0], ipw[T == 0])) / s,
               stringsAsFactors = FALSE)
  }))
  attr(out, "arm") <- arm; attr(out, "baseline") <- a$baseline
  out
}

#' @rdname so_overlap
#' @param placebo Placebo outcome columns.
#' @param ... Passed to [so_ate()] (for `so_placebo()`).
#' @return `so_placebo()`: the [so_ate()] results for the placebo outcomes, with
#'   `flag = TRUE` where `|t| >= 1.96`.
#' @export
so_placebo <- function(data, spec, placebo, ...) {
  fit <- so_ate(data, spec, outcomes = placebo, ...)
  r <- fit$results
  r$flag <- !is.na(r$tstat) & abs(r$tstat) >= 1.96
  attr(r, "method") <- fit$method
  r
}

.diag_args <- function(spec, arms, baseline, controls, factors, top) {
  st <- spec$settings; des <- spec$design
  if (is.null(baseline)) baseline <- if (!is.null(des)) des$baseline else spec$configurations[1]
  if (is.null(arms)) arms <- if (!is.null(des)) des$arms else setdiff(spec$configurations, baseline)
  if (is.null(controls)) controls <- st$controls
  if (is.null(factors) && !is.null(st$sector)) factors <- c(sector = st$sector, country = st$country)
  if (is.null(top)) top <- c(if (is.null(st$top_sectors)) 20L else st$top_sectors,
                             if (is.null(st$top_countries)) 15L else st$top_countries)
  if (is.null(controls)) stop("Give `controls`.", call. = FALSE)
  list(arms = arms, baseline = baseline, controls = controls, factors = factors, top = top)
}

.ps_fit <- function(data, spec, arm, baseline, controls, factors, top, weights) {
  cfg <- as.character(data[[spec$name]])
  sub <- data[!is.na(cfg) & cfg %in% c(arm, baseline), , drop = FALSE]
  if (nrow(sub) < 10) stop("Fewer than 10 firms in ", arm, " and ", baseline, ".", call. = FALSE)
  T <- as.integer(as.character(sub[[spec$name]]) == arm)
  W <- as.numeric(sub[[weights]]); W <- W / mean(W)
  X <- so_covariates(sub, controls, factors, top)
  e <- .fit_logit(X, T, X)
  list(e = pmin(pmax(e, 1e-6), 1 - 1e-6), T = T, W = W, X = X)
}
