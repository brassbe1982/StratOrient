#' Coefficient-stability bounds for configuration effects
#'
#' Bounds on each configuration's effect under selection on unobservables, in the
#' spirit of Oster (2019). For each arm, on the two-arm subsample (arm and
#' baseline), the effect is estimated by weighted least squares without controls
#' (`beta_short`, `R2_short`) and with the controls and fixed effects of
#' [so_ate()] (`beta_controls`, `R2_controls`). The bias-adjusted effect is
#' `beta_star = beta_controls - delta (beta_short - beta_controls)
#' (Rmax - R2_controls) / (R2_controls - R2_short)`, and `delta_zero` is the
#' relative degree of selection on unobservables (relative to observables) that
#' would make the effect zero.
#'
#' @param data A data frame with the configuration column.
#' @param spec An [so_index()] specification.
#' @param outcome Outcome column.
#' @param arms,baseline Arms and baseline (defaults as in [so_ate()]).
#' @param controls,factors,top Covariates, see [so_covariates()] (defaults from
#'   `spec$settings`).
#' @param weights Weight column. Default `"w"`.
#' @param delta Relative degree of selection on unobservables. Default 1 (as much
#'   selection on unobservables as on observables).
#' @param rmax_mult `Rmax = min(1, rmax_mult * R2_controls)`. Default 1.3 (Oster's
#'   suggestion from randomised studies).
#' @return Data frame, one row per arm: `n`, `beta_short`, `R2_short`,
#'   `beta_controls`, `R2_controls`, `Rmax`, `beta_star`, `delta_zero`, and
#'   `robust` (`TRUE` when `beta_star` has the sign of `beta_controls` and
#'   `|delta_zero| > 1`).
#' @references Oster, E. (2019). Unobservable selection and coefficient stability:
#'   Theory and evidence. *Journal of Business & Economic Statistics*, 37(2),
#'   187-204. \doi{10.1080/07350015.2016.1227711}
#' @examples
#' s <- so_sim(n = 3000, seed = 6)
#' so_oster(s, attr(s, "spec"), "y")
#' @export
so_oster <- function(data, spec, outcome, arms = NULL, baseline = NULL, controls = NULL, factors = NULL,
                     top = NULL, weights = "w", delta = 1, rmax_mult = 1.3) {
  a <- .diag_args(spec, arms, baseline, controls, factors, top)
  do.call(rbind, lapply(a$arms, function(arm) {
    cfg <- as.character(data[[spec$name]])
    sub <- data[!is.na(cfg) & cfg %in% c(arm, a$baseline) & !is.na(data[[outcome]]), , drop = FALSE]
    y <- as.numeric(sub[[outcome]])
    T <- as.integer(as.character(sub[[spec$name]]) == arm)
    w <- as.numeric(sub[[weights]]); w <- w / mean(w)
    X <- so_covariates(sub, a$controls, a$factors, a$top)
    fit_r2 <- function(M) {
      f <- stats::lm.wfit(M, y, w)
      cf <- f$coefficients; cf[is.na(cf)] <- 0
      r <- y - drop(M %*% cf); ybar <- sum(w * y) / sum(w)
      list(beta = unname(cf[2]), r2 = 1 - sum(w * r^2) / sum(w * (y - ybar)^2))
    }
    s0 <- fit_r2(cbind(1, T)); s1 <- fit_r2(cbind(1, T, X))
    rmax <- min(1, rmax_mult * s1$r2)
    den <- s1$r2 - s0$r2
    bstar <- if (abs(den) < 1e-12) NA_real_ else s1$beta - delta * (s0$beta - s1$beta) * (rmax - s1$r2) / den
    dzero <- if (abs((s0$beta - s1$beta) * (rmax - s1$r2)) < 1e-12) Inf else
      s1$beta * den / ((s0$beta - s1$beta) * (rmax - s1$r2))
    data.frame(arm = arm, baseline = a$baseline, outcome = outcome, n = length(y),
               beta_short = s0$beta, R2_short = s0$r2, beta_controls = s1$beta, R2_controls = s1$r2,
               Rmax = rmax, beta_star = bstar, delta_zero = dzero,
               robust = isTRUE(sign(bstar) == sign(s1$beta) && abs(dzero) > 1), stringsAsFactors = FALSE)
  }))
}
