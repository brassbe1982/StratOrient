#' Joint copula model of three performance outcomes
#'
#' Fits a trivariate copula regression of three continuous performance outcomes
#' (for example log sales, sales growth and employment growth) on configuration
#' dummies and controls, by full maximum likelihood with the author's 'TriCopula'
#' package, and reports the effect of each configuration on each outcome
#' together with the dependence between the outcomes. With
#' `dependence = "configuration"`, the correlations between outcomes may differ
#' across configurations (for example whether an orientation changes the
#' trade-off between growth and productivity).
#'
#' @param data A data frame with the configuration column (see [so_build()]).
#' @param spec An [so_index()] specification.
#' @param outcomes Three continuous outcome columns.
#' @param controls Control columns (numeric).
#' @param factors Optional factor columns added as fixed effects (keep their
#'   number of levels moderate).
#' @param arms,baseline Configurations compared with the baseline. Defaults: all
#'   configurations present against the no-component configuration.
#' @param margins Marginal distributions, recycled to three (see
#'   `TriCopula::tricopula()`). Default `"gaussian"`.
#' @param copula `"gaussian"`, `"student"` or `"pcc"`. Default `"gaussian"`.
#' @param dependence `"constant"` (default) or `"configuration"` (the copula
#'   correlations depend on the configuration dummies).
#' @param weights Weight column, used as sampling weights (sandwich covariance).
#'   Default `"w"`; `NULL` for none.
#' @param ... Passed to `TriCopula::tricopula()`.
#' @return An object of class `"so_copula"`: `fit` (the 'TriCopula' fit),
#'   `effects` (average effect of each arm versus the baseline on each outcome,
#'   with standard error, confidence limits and p-value, from
#'   `TriCopula::tc_effects()`), `dependence` (from `TriCopula::tc_dependence()`),
#'   `rho_by_configuration` (mean pairwise correlations by configuration when
#'   they vary), `formulas`, `n`.
#' @references Niankara, I. (2024). Evaluating the influence of digital strategy on
#'   the interplay between quality certification and sales performance using
#'   data science and machine learning algorithms. *Journal of Open Innovation:
#'   Technology, Market, and Complexity*, 10(3), 100354.
#'   \doi{10.1016/j.joitmc.2024.100354}
#' @examples
#' \donttest{
#' # TriCopula (GitHub): remotes::install_github("brassbe1982/TriCopula")
#' if (nzchar(system.file(package = "TriCopula"))) {
#'   spec <- so_catalogue_index("S-FIN")
#'   d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
#'   cp <- so_copula(d, spec, c("lnSales_usd", "sales_growth", "emp_growth"),
#'                   controls = c("firm_age", "log_emp"), arms = c("1_0_0", "1_1_1"))
#'   cp
#' }
#' }
#' @export
so_copula <- function(data, spec, outcomes, controls, factors = NULL, arms = NULL, baseline = NULL,
                      margins = "gaussian", copula = "gaussian", dependence = c("constant", "configuration"),
                      weights = "w", ...) {
  .need("TriCopula", "for so_copula() (remotes::install_github(\"brassbe1982/TriCopula\"))")
  tc <- function(f) getExportedValue("TriCopula", f)   # 'TriCopula' is on GitHub, not CRAN: looked up at run time
  dependence <- match.arg(dependence)
  stopifnot(inherits(spec, "so_index"), length(outcomes) == 3)
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  if (is.null(baseline)) baseline <- spec$configurations[1]
  cfg <- as.character(data[[spec$name]])
  if (is.null(arms)) arms <- setdiff(intersect(spec$configurations, unique(cfg)), baseline)
  vars <- c(outcomes, controls, factors, weights)
  miss <- setdiff(vars, names(data))
  if (length(miss)) stop("Columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  keep <- !is.na(cfg) & cfg %in% c(baseline, arms) & stats::complete.cases(data[, vars, drop = FALSE])
  d <- data[keep, , drop = FALSE]
  cfg <- cfg[keep]
  dn <- paste0("cfg_", gsub("_", "", arms))
  for (j in seq_along(arms)) d[[dn[j]]] <- as.integer(cfg == arms[j])
  for (f in factors) d[[f]] <- factor(d[[f]])
  rhs <- paste(c(dn, controls, factors), collapse = " + ")
  fml <- lapply(outcomes, function(o) stats::as.formula(paste(o, "~", rhs)))
  dep <- if (dependence == "configuration") stats::as.formula(paste("~", paste(dn, collapse = " + "))) else ~1
  w <- if (is.null(weights)) NULL else as.numeric(d[[weights]])
  fit <- tc("tricopula")(fml, d, margins = rep_len(margins, 3), copula = copula, dependence = dep,
                              weights = w, weights_type = if (is.null(w)) "auto" else "sampling", ...)
  eff <- do.call(rbind, lapply(seq_along(arms), function(j) {
    e <- tc("tc_effects")(fit, dn[j], values = c(0, 1))
    cbind(configuration = arms[j], baseline = baseline, e, stringsAsFactors = FALSE)
  }))
  rho_cfg <- NULL
  if (dependence == "configuration" && is.matrix(fit$rho) && nrow(fit$rho) == nrow(d)) {
    rho_cfg <- stats::aggregate(as.data.frame(fit$rho), list(configuration = cfg), mean)
  }
  structure(list(fit = fit, effects = eff, dependence = tc("tc_dependence")(fit),
                 rho_by_configuration = rho_cfg, formulas = fml, n = nrow(d), outcomes = outcomes,
                 baseline = baseline, arms = arms, spec = spec),
            class = "so_copula")
}

#' @export
print.so_copula <- function(x, digits = 3, ...) {
  cat("<so_copula> TriCopula ", x$fit$copula, " copula of ", paste(x$outcomes, collapse = ", "),
      " (n = ", x$n, "); effects vs ", x$baseline, "\n", sep = "")
  e <- x$effects
  e$stars <- so_stars(e$effect / e$std.error)
  print(format(e[, c("configuration", "outcome", "effect", "std.error", "p.value", "stars")], digits = digits),
        row.names = FALSE)
  r <- x$dependence[grepl("^rho", rownames(x$dependence)), , drop = FALSE]
  if (nrow(r)) { cat("Dependence between outcomes:\n"); print(round(r, digits)) }
  invisible(x)
}
