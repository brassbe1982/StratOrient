#' Simulate firm data with known configuration effects
#'
#' Generates firms with `K` binary strategy components whose adoption depends on
#' observed covariates (confounding), and outcomes whose configuration effects
#' are known. Used for tests, examples and the Monte Carlo study in
#' `inst/montecarlo/`.
#'
#' Data-generating process. Covariates: firm size `x1` and age `x2` (standard
#' normal), female ownership `x3` (Bernoulli 0.3), a sector factor and a country
#' factor with random effects. Component `k` is adopted with probability
#' `plogis(alpha_k + confounding * (x1 + 0.5 x2) + rho * u + c_country)`, where the
#' shared draw `u` makes components positively correlated but does not enter the
#' outcomes, so effects are identified by the observed covariates. The configuration
#' effect is `tau(s) = sum_k main_k s_k + complementarity * prod_k s_k` (relative to
#' the no-component configuration), and
#' * continuous outcome `y = 10 + tau(s) + 0.8 x1 + 0.3 x2 + 0.2 x3 + sector +
#'   country + e`, `e ~ N(0, sigma^2)`;
#' * binary outcome `y_bin = 1{-0.5 + tau(s) + 0.5 x1 + country + v > 0}` with
#'   `v ~ N(0, 1)` (probit).
#'
#' @param n Number of firms. Default 3000.
#' @param K Number of components. Default 3.
#' @param main Main effects of the components (recycled). Default `c(0.30, 0.15, 0.10)`.
#' @param complementarity Effect of holding all components on top of the main
#'   effects (the true superadditivity contrast). Default 0.20.
#' @param alpha Adoption intercepts (recycled); lower values give rarer
#'   configurations. Default 0 for every component.
#' @param confounding Strength of the dependence of adoption on size and age.
#'   Default 0.8.
#' @param rho Strength of the common adoption factor. Default 1.
#' @param sigma Standard deviation of the continuous outcome's error. Default 1.
#' @param n_sector,n_country Number of sectors and countries. Defaults 8 and 10.
#' @param weights Simulate survey weights? `TRUE` (default): gamma distributed,
#'   independent of the outcomes; `"informative"`: correlated with size (see
#'   Details); `FALSE`: all weights 1.
#' @param nonlinear Add nonlinear confounding: the term
#'   `h = (x1^2 - 1) / sqrt(2) + 1.5 (1{x2 > 0} - 0.5)` enters adoption (times
#'   `confounding`) and both outcomes (times 0.8 and 0.5), so that models linear in
#'   `x1` and `x2` are misspecified. Default `FALSE`.
#' @param seed Optional seed (set with [set.seed()]).
#' @param n_survey Number of surveys (for example economy-years), nested in the
#'   countries. Default 0 (no survey layer). With surveys, the data gain a
#'   `survey` column and firms of one survey can share shocks (see `survey_sd`
#'   and `tau_sd`), the setting in which survey-clustered standard errors
#'   ([so_cluster_se()]) are needed.
#' @param survey_sd Standard deviation of survey intercepts in `y`. Default 0.
#' @param tau_sd Standard deviation of survey-level effect heterogeneity: the
#'   effects on `y` of firms in survey `g` are `tau(s) (1 + v_g)`,
#'   `v_g ~ N(0, tau_sd^2)`. Default 0.
#' @param het Firm-level effect heterogeneity in size: effects on `y` are
#'   multiplied by `1 + het * x1`. Default 0.
#' @details With `weights = "informative"`, the gamma weights are multiplied by
#'   `exp(-0.5 x1)` (larger firms over-sampled, as in the WBES size strata), so
#'   the weights are correlated with size and, through it, with the outcomes and,
#'   with `het`, with the effects. With heterogeneous effects (`het`, `tau_sd`)
#'   the true effects on `y` are weighted means of the firm-level effects over the
#'   relevant population ([so_truth()]). The defaults reproduce the data sets of
#'   earlier versions exactly.
#' @return A data frame with `firm_id`, covariates `x1`, `x2`, `x3`, `sector`,
#'   `country`, components `c1`, ..., `cK`, the configuration code `config`,
#'   outcomes `y` and `y_bin`, weights `w`, and `survey` when `n_survey > 0`. Attributes: `truth` (true effects
#'   of every configuration relative to `"0_..._0"` for both outcomes, see
#'   [so_truth()]) and `spec` (an [so_index()] for the simulated components).
#' @examples
#' s <- so_sim(n = 1000, seed = 1)
#' head(s)
#' so_truth(s)
#' table(s$config)
#' @export
so_sim <- function(n = 3000L, K = 3L, main = c(0.30, 0.15, 0.10), complementarity = 0.20,
                   alpha = 0, confounding = 0.8, rho = 1, sigma = 1, n_sector = 8L,
                   n_country = 10L, weights = TRUE, nonlinear = FALSE, seed = NULL,
                   n_survey = 0L, survey_sd = 0, tau_sd = 0, het = 0) {
  if (!is.null(seed)) set.seed(seed)
  informative <- identical(weights, "informative")
  if (!informative && !is.logical(weights)) stop("`weights` must be TRUE, FALSE or \"informative\".", call. = FALSE)
  main <- rep_len(main, K); alpha <- rep_len(alpha, K)
  x1 <- stats::rnorm(n); x2 <- stats::rnorm(n); x3 <- stats::rbinom(n, 1, 0.3)
  sn <- paste0("S", seq_len(n_sector))
  cn <- paste0("C", formatC(seq_len(n_country), width = 2, flag = "0"))
  sector <- sample(sn, n, replace = TRUE)
  if (n_survey > 0) {
    ## surveys nested in countries (survey j belongs to country ((j - 1) mod n_country) + 1)
    sv_id <- sample.int(n_survey, n, replace = TRUE)
    country <- cn[(sv_id - 1L) %% n_country + 1L]
    survey <- paste0(country, "_W", formatC(sv_id, width = nchar(n_survey), flag = "0"))
  } else {
    country <- sample(cn, n, replace = TRUE)
  }
  se <- stats::setNames(stats::rnorm(n_sector, 0, 0.3), sn)
  ce <- stats::setNames(stats::rnorm(n_country, 0, 0.5), cn)
  ca <- matrix(stats::rnorm(n_country * K, 0, 0.3), n_country, K, dimnames = list(cn, NULL))
  u <- stats::rnorm(n)
  h <- if (nonlinear) (x1^2 - 1) / sqrt(2) + 1.5 * ((x2 > 0) - 0.5) else rep(0, n)
  B <- vapply(seq_len(K), function(k)
    stats::rbinom(n, 1, stats::plogis(alpha[k] + confounding * (x1 + 0.5 * x2 + h) + rho * u +
                                        ca[country, k])),
    numeric(n))
  colnames(B) <- paste0("c", seq_len(K))
  tau_of <- function(bits) sum(main * bits) + complementarity * prod(bits)
  tau <- apply(B, 1, tau_of)
  y <- 10 + tau + 0.8 * x1 + 0.3 * x2 + 0.2 * x3 + 0.8 * h + se[sector] + ce[country] +
    stats::rnorm(n, 0, sigma)
  lin_b <- unname(-0.5 + 0.5 * x1 + 0.5 * h + ce[country])
  y_bin <- as.integer(lin_b + tau + stats::rnorm(n) > 0)
  w <- if (isTRUE(weights) || informative) stats::rgamma(n, 4, 4) else rep(1, n)
  ## informative weights: larger firms are over-sampled, so their weights are smaller (as in WBES)
  if (informative) { w <- w * exp(-0.5 * x1); w <- w / mean(w) }
  ## effect modifiers (drawn after all default draws, so defaults reproduce earlier data sets):
  ## firm-level heterogeneity in size and survey-level heterogeneity; survey intercepts in y
  m <- rep(1, n)
  if (het != 0) m <- m * (1 + het * x1)
  if (n_survey > 0 && (survey_sd > 0 || tau_sd > 0)) {
    sv_int <- stats::rnorm(n_survey, 0, survey_sd); sv_tau <- stats::rnorm(n_survey, 0, tau_sd)
    m <- m * (1 + sv_tau[sv_id])
    y <- y + sv_int[sv_id]
  }
  if (any(m != 1)) y <- y + tau * (m - 1)
  d <- data.frame(firm_id = seq_len(n), x1 = x1, x2 = x2, x3 = x3, sector = sector, country = country,
                  B, y = unname(y), y_bin = y_bin, w = w, stringsAsFactors = FALSE)
  if (n_survey > 0) d$survey <- survey
  cfg <- so_configurations(K)
  bits <- lapply(strsplit(cfg, "_", fixed = TRUE), as.integer)
  t_cfg <- vapply(bits, tau_of, 0)
  ## true effects relative to the no-component configuration (y: weighted mean of the firm-level
  ## effect modifier over all firms; 1 without heterogeneity)
  mbar <- if (any(m != 1)) stats::weighted.mean(m, w) else 1
  truth <- data.frame(configuration = cfg, ATE_y = (t_cfg - t_cfg[1]) * mbar,
                      ATE_y_bin = vapply(t_cfg, function(t) mean(stats::pnorm(lin_b + t) - stats::pnorm(lin_b + t_cfg[1])), 0),
                      stringsAsFactors = FALSE)
  spec <- so_index("config", stats::setNames(colnames(B), paste0("C", seq_len(K))),
                   design = so_design("standard", K = K),
                   contrasts = list(superadditivity = so_contrast_superadditivity(K)),
                   settings = list(controls = c("x1", "x2", "x3"), sector = "sector", country = "country",
                                   top_sectors = n_sector, top_countries = n_country))
  d <- so_build(d, spec, check = FALSE)
  attr(d, "truth") <- truth
  attr(d, "superadditivity") <- c(y = complementarity * mbar,
                                  y_bin = sum(c(1, rep(-1, K)) * truth$ATE_y_bin[match(
                                    c(cfg[length(cfg)], vapply(seq_len(K), function(k)
                                      paste(as.integer(seq_len(K) == k), collapse = "_"), "")),
                                    truth$configuration)]))
  attr(d, "spec") <- spec
  attr(d, "dgp") <- list(n = n, K = K, main = main, complementarity = complementarity, alpha = alpha,
                         confounding = confounding, rho = rho, sigma = sigma, nonlinear = nonlinear,
                         tau = stats::setNames(t_cfg, cfg), lin_b = lin_b, ca = ca)
  if (any(m != 1)) attr(d, "dgp")$m <- m   # firm-level effect modifier of y
  d
}

#' @rdname so_sim
#' @param sim Output of `so_sim()`.
#' @param population `"pair"` (default): the effect of each configuration is
#'   averaged, with the weights `w`, over the firms in that configuration or the
#'   baseline, which is what DR ([so_ate()] with `method = "dr"`) estimates on each
#'   two-arm subsample; `"all"`: averaged over all firms; `"overlap"`: the target
#'   of partialling-out DML with a clipped propensity score,
#'   `sum_i w_i e_i (1 - e_i) Delta_i / sum_i w_i [e_i (1 - et_i)^2 + (1 - e_i) et_i^2]`
#'   over the two-arm subsample, with `e_i` the true probability of the arm given
#'   the arm or the baseline and `et_i` its clipped value. For the continuous
#'   outcome (homogeneous effects) `"pair"` and `"all"` coincide and `"overlap"`
#'   differs only through clipping.
#' @param clip Clipping bound for `population = "overlap"`. Default 0.05.
#' @return `so_truth()`: data frame of true configuration effects (relative to the
#'   no-component configuration) for `y` (`ATE_y`) and `y_bin` (`ATE_y_bin`), with
#'   attribute `superadditivity` (true superadditivity contrast for both outcomes).
#' @export
so_truth <- function(sim, population = c("pair", "all", "overlap"), clip = 0.05) {
  population <- match.arg(population)
  t <- attr(sim, "truth"); g <- attr(sim, "dgp")
  if (is.null(t)) stop("Not an so_sim() data set.", call. = FALSE)
  if (population == "all" || is.null(g$lin_b)) {
    attr(t, "superadditivity") <- attr(sim, "superadditivity")
    return(t)
  }
  cfg <- t$configuration; base <- cfg[1]; tau <- g$tau
  s <- as.character(sim$config)
  if (population == "overlap") {
    if (is.null(g$ca)) stop("This so_sim() data set does not store the adoption effects; simulate it again.",
                            call. = FALSE)
    pi_s <- .config_probs(sim, g)
    th <- function(a, delta) {
      i <- s %in% c(a, base)
      e <- pi_s[i, a] / (pi_s[i, a] + pi_s[i, base]); et <- pmin(pmax(e, clip), 1 - clip)
      w <- sim$w[i]
      sum(w * e * (1 - e) * delta[i]) / sum(w * (e * (1 - et)^2 + (1 - e) * et^2))
    }
    dm <- if (is.null(g[["m"]])) rep(1, nrow(sim)) else g[["m"]]
    t$ATE_y <- vapply(cfg, function(a) if (a == base) 0 else th(a, rep(tau[[a]] - tau[[base]], nrow(sim)) * dm), 0)
    t$ATE_y_bin <- vapply(cfg, function(a) if (a == base) 0 else
      th(a, stats::pnorm(g$lin_b + tau[[a]]) - stats::pnorm(g$lin_b + tau[[base]])), 0)
    sa <- so_contrast_superadditivity(g$K)
    k <- match(names(sa$coef), cfg)
    attr(t, "superadditivity") <- c(y = sum(sa$coef * t$ATE_y[k]), y_bin = sum(sa$coef * t$ATE_y_bin[k]))
    attr(t, "population") <- "overlap"
    return(t)
  }
  t$ATE_y_bin <- vapply(cfg, function(a) {
    i <- s %in% c(a, base)
    if (!any(i)) return(NA_real_)
    stats::weighted.mean(stats::pnorm(g$lin_b[i] + tau[[a]]) - stats::pnorm(g$lin_b[i] + tau[[base]]), sim$w[i])
  }, 0)
  sa <- so_contrast_superadditivity(g$K)
  sa_y <- attr(sim, "superadditivity")[["y"]]
  if (!is.null(g[["m"]])) {
    ## heterogeneous effects: weighted mean of the firm-level effect over each two-arm subsample
    t$ATE_y <- vapply(cfg, function(a) {
      i <- s %in% c(a, base)
      if (a == base) 0 else if (!any(i)) NA_real_ else (tau[[a]] - tau[[base]]) * stats::weighted.mean(g[["m"]][i], sim$w[i])
    }, 0)
    sa_y <- sum(sa$coef * t$ATE_y[match(names(sa$coef), cfg)])
  }
  attr(t, "superadditivity") <- c(y = sa_y, y_bin = sum(sa$coef * t$ATE_y_bin[match(names(sa$coef), cfg)]))
  attr(t, "population") <- "pair"
  t
}

## True configuration probabilities pi_s(X) = E_u[prod_k p_k^s_k (1 - p_k)^(1 - s_k)],
## integrated over the common adoption factor u ~ N(0, 1) on a fine grid
.config_probs <- function(sim, g) {
  u <- seq(-6, 6, length.out = 121); wu <- stats::dnorm(u); wu <- wu / sum(wu)
  h <- if (isTRUE(g$nonlinear)) (sim$x1^2 - 1) / sqrt(2) + 1.5 * ((sim$x2 > 0) - 0.5) else 0
  base_lin <- g$confounding * (sim$x1 + 0.5 * sim$x2 + h)
  cfg <- so_configurations(g$K)
  bits <- lapply(strsplit(cfg, "_", fixed = TRUE), as.integer)
  out <- matrix(0, nrow(sim), length(cfg), dimnames = list(NULL, cfg))
  for (q in seq_along(u)) {
    p <- vapply(seq_len(g$K), function(k)
      stats::plogis(g$alpha[k] + base_lin + g$rho * u[q] + g$ca[sim$country, k]), numeric(nrow(sim)))
    if (is.null(dim(p))) p <- matrix(p, nrow = nrow(sim))
    for (j in seq_along(cfg)) {
      b <- bits[[j]]
      M <- sweep(p, 2, b, "*") + sweep(1 - p, 2, 1 - b, "*")
      out[, j] <- out[, j] + wu[q] * exp(rowSums(log(M)))
    }
  }
  out
}
