#' Bootstrap standard errors for configuration effects
#'
#' Resamples firms (or clusters of firms, for example surveys) with replacement
#' and re-runs the whole estimation, nuisance models included, on every
#' resample. The bootstrap standard errors therefore include the variance from
#' estimating the nuisance models, which the influence-function standard errors
#' can miss when cells are small or many propensities are clipped (as the Monte
#' Carlo study of the package shows for DR in rare-adoption designs).
#'
#' @param data,spec,outcomes As in [so_ate()].
#' @param estimator Estimation function: [so_ate()] (default) or
#'   [so_ate_joint()].
#' @param B Number of bootstrap replications. Default 199.
#' @param cluster Optional cluster column (resampled as whole clusters).
#' @param contrasts Optional named list of [so_contrast()] objects, bootstrapped
#'   as well.
#' @param seed Seed of the resampling. Default 1.
#' @param ... Passed to `estimator` (for example `method`, `learner`, `controls`).
#' @return A list with `estimates` (the estimate on the full data, bootstrap
#'   standard error, 2.5% and 97.5% percentile limits and the number of valid
#'   replications, for each arm and outcome and each contrast), `fit` (the
#'   full-data fit) and `replicates` (matrix of replicate estimates).
#' @examples
#' \donttest{
#' s <- so_sim(n = 1500, seed = 3)
#' bt <- so_bootstrap(s, attr(s, "spec"), "y", B = 30, method = "dr",
#'                    learner = so_learner_lm(),
#'                    contrasts = list(SA = so_contrast_superadditivity(3)))
#' bt$estimates
#' }
#' @export
so_bootstrap <- function(data, spec, outcomes, estimator = so_ate, B = 199L, cluster = NULL, contrasts = NULL,
                         seed = 1L, ...) {
  fit <- estimator(data, spec, outcomes, ...)
  nm <- spec$name
  key <- function(r) paste(r$outcome, r[[nm]], sep = "|")
  base <- fit$results
  cvals <- function(f) {
    if (is.null(contrasts)) return(numeric(0))
    unlist(lapply(names(contrasts), function(cn) {
      cc <- contrasts[[cn]]
      stats::setNames(vapply(outcomes, function(o) {
        r <- f$results[f$results$outcome == o, ]
        a <- stats::setNames(r$ATE, r[[nm]])
        if (!all(names(cc$coef) %in% names(a))) NA_real_ else sum(cc$coef * a[names(cc$coef)])
      }, 0), paste(outcomes, cn, sep = "|"))
    }))
  }
  est0 <- c(stats::setNames(base$ATE, key(base)), cvals(fit))
  set.seed(seed)
  seeds <- sample.int(.Machine$integer.max, B)
  units <- if (is.null(cluster)) seq_len(nrow(data)) else unique(data[[cluster]])
  reps <- matrix(NA_real_, B, length(est0), dimnames = list(NULL, names(est0)))
  for (b in seq_len(B)) {
    set.seed(seeds[b])
    draw <- sample(units, length(units), replace = TRUE)
    rows <- if (is.null(cluster)) draw else unlist(lapply(draw, function(u) which(data[[cluster]] == u)))
    db <- data[rows, , drop = FALSE]
    db$firm_id <- seq_len(nrow(db))
    fb <- tryCatch(estimator(db, spec, outcomes, ...), error = function(e) NULL)
    if (is.null(fb)) next
    r <- fb$results
    v <- c(stats::setNames(r$ATE, key(r)), cvals(fb))
    reps[b, intersect(names(v), colnames(reps))] <- v[intersect(names(v), colnames(reps))]
  }
  q <- function(x, p) if (sum(!is.na(x)) < 2) NA_real_ else stats::quantile(x, p, na.rm = TRUE, names = FALSE)
  ## split at the first "|" only: contrast names may themselves contain "|"
  cut <- regexpr("|", names(est0), fixed = TRUE)
  out <- data.frame(outcome = substr(names(est0), 1L, cut - 1L),
                    target = substr(names(est0), cut + 1L, nchar(names(est0))),
                    estimate = unname(est0), SE_boot = apply(reps, 2, stats::sd, na.rm = TRUE),
                    lower = apply(reps, 2, q, 0.025), upper = apply(reps, 2, q, 0.975),
                    B_valid = colSums(!is.na(reps)), stringsAsFactors = FALSE)
  rownames(out) <- NULL
  list(estimates = out, fit = fit, replicates = reps)
}
