## Summary of the second Monte Carlo study (mc_v2.R): one row per cell, estimator
## and target. Each estimator is judged against its own truth (stored per draw).
## Columns: truth (mean), bias and its Monte Carlo SE, bias * sqrt(n), RMSE, SD,
## mean SE / SD and 95% coverage (with Monte Carlo SE) for SE, SE_design and
## SE_cluster, mean n used, seconds per fit, number of valid replications.
mc_v2_summarise <- function(raw) {
  raw <- raw[is.finite(raw$estimate), ]
  key <- paste(raw$cell, raw$estimator, raw$target, sep = "\r")
  out <- lapply(split(raw, key), function(d) {
    err <- d$estimate - d$truth
    R <- nrow(d); sdv <- stats::sd(d$estimate)
    cov <- function(se) { ok <- is.finite(se); mean(abs(err[ok]) <= stats::qnorm(0.975) * se[ok]) }
    cv <- c(se = cov(d$se), se_design = cov(d$se_design), se_cluster = cov(d$se_cluster))
    data.frame(cell = d$cell[1], n = d$n[1], estimator = d$estimator[1], target = d$target[1], reps = R,
               truth = mean(d$truth), bias = mean(err), bias_mcse = stats::sd(err) / sqrt(R),
               bias_sqrt_n = mean(err) * sqrt(d$n[1]), rmse = sqrt(mean(err^2)), sd = sdv,
               se_sd = mean(d$se, na.rm = TRUE) / sdv, se_design_sd = mean(d$se_design, na.rm = TRUE) / sdv,
               se_cluster_sd = mean(d$se_cluster, na.rm = TRUE) / sdv,
               cover_se = cv[["se"]], cover_design = cv[["se_design"]], cover_cluster = cv[["se_cluster"]],
               cover_mcse = sqrt(0.95 * 0.05 / R), n_used = mean(d$n_used, na.rm = TRUE),
               seconds = mean(d$seconds), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out); rownames(out) <- NULL
  ord <- c("ols", "dr_lm", "dml_lm", "joint_lm", "dr_rf", "dml_deep", "dr_stack")
  out[order(out$cell, match(out$estimator, ord), out$target), ]
}
