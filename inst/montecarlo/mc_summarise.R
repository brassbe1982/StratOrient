## ============================================================================
## mc_summarise.R  -  summary of Monte Carlo draws (sourced by
## mc_configuration_effects.R and mc_resummarise.R)
##
## `raw` has one row per replication x estimator x outcome x target with
## `estimate`, `se`, `se_design`, `truth` (pair population: the DR target) and
## `truth_overlap` (clip-aware overlap-weighted effect: the DML target).
## Each estimator is judged against its own estimand (`own`): overlap for DML
## estimators, pair otherwise; both truths are reported.
## ============================================================================
mc_summarise <- function(raw) {
  raw$own_truth <- ifelse(grepl("^dml", raw$estimator) & !is.na(raw$truth_overlap), raw$truth_overlap, raw$truth)
  key <- paste(raw$scenario, raw$estimator, raw$outcome, raw$target, sep = "|")
  out <- do.call(rbind, lapply(split(raw, key), function(d) {
    ok <- is.finite(d$estimate)
    d <- d[ok, , drop = FALSE]
    R <- nrow(d)
    err <- d$estimate - d$truth; err_ow <- d$estimate - d$truth_overlap; err_own <- d$estimate - d$own_truth
    cov <- function(e, s) if (all(is.na(s))) NA_real_ else mean(abs(e) <= 1.96 * s, na.rm = TRUE)
    sdev <- stats::sd(d$estimate)
    c_own <- cov(err_own, d$se_design)
    data.frame(scenario = d$scenario[1], estimator = d$estimator[1], outcome = d$outcome[1], target = d$target[1],
               estimand = if (grepl("^dml", d$estimator[1])) "overlap" else "pair",
               reps = R, n_valid = sum(ok),
               truth = mean(d$truth), truth_overlap = mean(d$truth_overlap),
               mean_estimate = mean(d$estimate),
               bias = mean(err), bias_overlap = mean(err_ow), bias_own = mean(err_own),
               rel_bias_own = mean(err_own) / abs(mean(d$own_truth)),
               rmse_own = sqrt(mean(err_own^2)), sd = sdev,
               mean_se = mean(d$se, na.rm = TRUE), mean_se_design = mean(d$se_design, na.rm = TRUE),
               se_sd_ratio = mean(d$se, na.rm = TRUE) / sdev,
               se_design_sd_ratio = mean(d$se_design, na.rm = TRUE) / sdev,
               coverage95 = cov(err, d$se), coverage95_design = cov(err, d$se_design),
               coverage95_design_own = c_own,
               mcse_bias = sdev / sqrt(R),
               mcse_coverage = if (is.na(c_own)) NA_real_ else sqrt(c_own * (1 - c_own) / R),
               seconds = mean(d$seconds), stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out[order(out$scenario, out$outcome, out$target, out$estimator), ]
}
