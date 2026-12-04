## Firm-level contributions of a contrast of an so_ate fit (linearisation, "design" version):
## u_i = sum_s c_s W_is psi_is / n_s, the influence of firm i on the estimated contrast, and
## mass_i = sum_s c_s^2 W_is / n_s / sum_s c_s^2 (sums to 1 over firms), used to impose a null
## on the contrast in the wild cluster bootstrap. Returns a data frame (id, u, mass) with one
## row per firm, or NULL when an arm has no influence values.
.contrast_parts <- function(fit, coef, outcome) {
  pieces <- lapply(names(coef), function(s) {
    p <- fit$psi[[paste(outcome, s, sep = "|")]]
    if (is.null(p) || !nrow(p)) return(NULL)
    data.frame(id = as.character(p$id), u = coef[[s]] * p$W * p$psi / p$n[1],
               mass = coef[[s]]^2 * p$W / p$n[1] / sum(coef^2), stringsAsFactors = FALSE)
  })
  if (any(vapply(pieces, is.null, TRUE))) return(NULL)
  P <- do.call(rbind, pieces)
  data.frame(id = unique(P$id), u = as.numeric(rowsum(P$u, P$id, reorder = FALSE)),
             mass = as.numeric(rowsum(P$mass, P$id, reorder = FALSE)), stringsAsFactors = FALSE)
}

.contrast_estimate <- function(fit, coef, outcome) {
  r <- fit$results[fit$results$outcome == outcome, ]
  a <- stats::setNames(r$ATE, as.character(r[[fit$spec$name]]))
  if (!all(names(coef) %in% names(a))) return(NA_real_)
  sum(coef * a[names(coef)])
}

## Auxiliary weights of the wild bootstrap (B x G); Rademacher draws are enumerated when
## 2^G <= B (the exact sign-flip distribution)
.wild_weights <- function(G, B, type) {
  if (type == "rademacher" && 2^G <= B)
    return(as.matrix(expand.grid(rep(list(c(-1, 1)), G), KEEP.OUT.ATTRS = FALSE)))
  v <- switch(type,
              rademacher = sample(c(-1, 1), B * G, replace = TRUE),
              webb = sample(c(-sqrt(1.5), -1, -sqrt(0.5), sqrt(0.5), 1, sqrt(1.5)), B * G, replace = TRUE),
              mammen = {
                p <- (sqrt(5) + 1) / (2 * sqrt(5))
                ifelse(stats::runif(B * G) < p, -(sqrt(5) - 1) / 2, (sqrt(5) + 1) / 2)
              })
  matrix(v, B, G)
}

## Wild cluster bootstrap-t for a linear statistic with cluster scores S (sum zero) and masses m
## (sum one): the restricted version (null imposed, WCR) gives the p-value, the unrestricted
## version (WCU) the symmetric percentile-t interval.
.wild_t <- function(S, m, est, null, B, type, level) {
  G <- length(S)
  se <- sqrt(sum(S^2))
  V <- .wild_weights(G, B, type)
  stat <- function(Sg) {
    A <- sweep(V, 2, Sg, `*`)
    Tb <- rowSums(A)
    R <- A - outer(Tb, m)
    Tb / sqrt(rowSums(R^2))
  }
  t_obs <- (est - null) / se
  tr <- stat(S + (est - null) * m)
  tu <- stat(S)
  q <- stats::quantile(abs(tu), level, na.rm = TRUE, names = FALSE)
  c(p_wild = mean(abs(tr) >= abs(t_obs) - 1e-12, na.rm = TRUE), lower_wild = est - q * se,
    upper_wild = est + q * se, B_wild = nrow(V))
}

## Few-cluster summaries of one statistic from its firm contributions (u, mass) and clusters g
.few_cluster <- function(est, u, mass, g, null, wild, B, type, level) {
  S <- as.numeric(rowsum(u, g, reorder = FALSE)); m <- as.numeric(rowsum(mass, g, reorder = FALSE))
  G <- length(S); se <- sqrt(sum(S^2)); z <- (est - null) / se
  se1 <- se * sqrt(G / (G - 1))
  out <- c(estimate = est, SE_cluster = se, G = G, z = z, p_normal = 2 * stats::pnorm(-abs(z)),
           SE_CR1 = se1, p_t = 2 * stats::pt(-abs((est - null) / se1), df = G - 1),
           top_share = if (se > 0) max(S^2) / se^2 else NA_real_)
  if (wild) out <- c(out, .wild_t(S, m, est, null, B, type, level))
  out
}

#' Few-cluster inference for configuration effects: wild cluster bootstrap
#'
#' With few clusters (for example surveys, or countries), the cluster-robust
#' standard error `SE_cluster` ([so_cluster_se()]) is biased down and normal
#' critical values over-reject (MacKinnon, Nielsen and Webb, 2023).
#' `so_wild_cluster()` adds, for every arm and every contrast of a clustered
#' [so_ate()] or [so_ate_joint()] fit, three few-cluster alternatives computed from
#' the firm-level influence values the fit stores (no model is re-estimated):
#' * `p_t`: the CR1 standard error `SE_cluster sqrt(G / (G - 1))` with `t(G - 1)`
#'   critical values;
#' * `p_wild`: the restricted wild cluster bootstrap-t (null imposed) on the
#'   cluster sums of the influence values (a score bootstrap, Kline and Santos,
#'   2012), with Webb six-point weights by default (Rademacher draws are enumerated
#'   when `2^G <= B`);
#' * `lower_wild`, `upper_wild`: the unrestricted wild bootstrap-t interval
#'   (symmetric percentile-t).
#'
#' The null is imposed by shifting the cluster scores in proportion to the
#' clusters' share of the (contrast-weighted) survey weight. `top_share`, the
#' largest cluster's share of the squared cluster scores, flags degenerate
#' clustered standard errors: when one cluster carries most of the variance
#' (for example after heavy trimming of a rare configuration), no cluster-based
#' inference is reliable.
#'
#' @param fit An [so_ate()] or [so_ate_joint()] result with clusters (argument
#'   `cluster`, or [so_cluster_se()]).
#' @param contrasts Optional named list of [so_contrast()] objects.
#' @param arms Report every arm as well? Default `TRUE`.
#' @param outcomes Outcomes. Default: all outcomes of `fit`.
#' @param null Value under the null hypothesis: one number, or a named vector with
#'   one value per target (arm or contrast name; targets not named use 0). Default 0.
#' @param wild Run the wild bootstrap? Default `TRUE`; `FALSE` reports only the
#'   analytic columns.
#' @param B Bootstrap draws. Default 999.
#' @param type Auxiliary weights: `"webb"` (default), `"rademacher"` or `"mammen"`.
#' @param seed Seed of the draws (`NULL` leaves the generator untouched). Default 1.
#' @param level Confidence level of the interval. Default 0.95.
#' @return Data frame with `outcome`, `target` (arm or contrast name),
#'   `estimate`, `SE_cluster`, `G` (clusters), `z`, `p_normal`, `SE_CR1`, `p_t`,
#'   `top_share` and, with `wild`, `p_wild`, `lower_wild`, `upper_wild`,
#'   `B_wild` (draws used).
#' @references MacKinnon, J. G., Nielsen, M. O. and Webb, M. D. (2023).
#'   Cluster-robust inference: a guide to empirical practice. *Journal of
#'   Econometrics*, 232(2), 272-299. \doi{10.1016/j.jeconom.2022.04.001}
#'
#'   Kline, P. and Santos, A. (2012). A score based approach to wild bootstrap
#'   inference. *Journal of Econometric Methods*, 1(1), 23-41.
#'   \doi{10.1515/2156-6674.1006}
#' @examples
#' s <- so_sim(n = 2000, seed = 4, n_survey = 12, tau_sd = 0.5)
#' spec <- attr(s, "spec")
#' dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "survey")
#' so_wild_cluster(dr, list(SA = so_contrast_superadditivity(3)), arms = FALSE, B = 199)
#' @export
so_wild_cluster <- function(fit, contrasts = NULL, arms = TRUE, outcomes = fit$outcomes, null = 0,
                            wild = TRUE, B = 999L, type = c("webb", "rademacher", "mammen"), seed = 1L,
                            level = 0.95) {
  stopifnot(inherits(fit, "so_ate"))
  type <- match.arg(type)
  if (is.null(fit$cluster)) stop("The fit has no clusters: use `cluster` in so_ate() or so_cluster_se().", call. = FALSE)
  if (!is.null(contrasts) && (!is.list(contrasts) || is.null(names(contrasts)) ||
                              !all(vapply(contrasts, inherits, TRUE, "so_contrast"))))
    stop("`contrasts` must be a named list of so_contrast objects.", call. = FALSE)
  targets <- list()
  if (arms) for (a in fit$arms) targets[[a]] <- stats::setNames(1, a)
  for (cn in names(contrasts)) {
    cc <- contrasts[[cn]]
    if (!identical(cc$baseline, fit$baseline))
      stop("The baseline of contrast ", cn, " differs from the fit's.", call. = FALSE)
    targets[[cn]] <- cc$coef
  }
  if (!is.null(seed)) set.seed(seed)
  res <- list()
  for (o in outcomes) for (tn in names(targets)) {
    cf <- targets[[tn]]
    P <- .contrast_parts(fit, cf, o)
    est <- .contrast_estimate(fit, cf, o)
    if (is.null(P) || is.na(est)) next
    h0 <- if (!is.null(names(null))) { if (tn %in% names(null)) null[[tn]] else 0 } else null[[1]]
    v <- .few_cluster(est, P$u, P$mass, fit$cluster[P$id], h0, wild, B, type, level)
    res[[length(res) + 1]] <- data.frame(outcome = o, target = tn, as.list(v), stringsAsFactors = FALSE)
  }
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  attr(out, "type") <- type
  out
}

#' Test of the gap between pairwise and joint contrasts (Proposition A)
#'
#' A contrast of pairwise effects ([so_ate()]: each arm against the baseline on
#' its own two-configuration subsample) estimates
#' `L_pair = sum_s c_s E{tau_s(X) | S in {s, b}}`, while the same contrast of
#' joint effects ([so_ate_joint()]: one population) estimates the all-firm
#' contrast `L_all = sum_s c_s E{tau_s(X)}`. They differ by
#' `sum_s c_s Cov{tau_s(X), w_s(X)}`, with `w_s(x) = {p_s(x) + p_b(x)} / P(S in {s, b})`
#' the density ratio of the pair population: under effect heterogeneity that
#' covaries with membership of the pair populations, a pairwise superadditivity
#' contrast can differ from zero although the interaction is zero for every firm.
#'
#' `so_gap_test()` estimates the gap `D = L_pair - L_all` and tests `D = 0`. Both
#' fits are linear in their firm-level influence values, so `D` has influence
#' value `phi_pair_i - phi_joint_i`, where `phi_i = sum_s c_s W_is psi_is / n_s`
#' sums the firm's contributions over the arms of each fit (baseline firms enter
#' every pairwise arm); `SE = sqrt(sum_i (phi_pair_i - phi_joint_i)^2)`. With
#' clusters in both fits the contributions are summed within clusters
#' (`SE_cluster`), and the few-cluster columns of [so_wild_cluster()] are added.
#' A rejection says that the pairwise contrast is not an interaction in the
#' all-firm population; it does not say which one is "right".
#'
#' @param pair An [so_ate()] result (method `"dr"` or `"dml"`).
#' @param joint An [so_ate_joint()] result on the same firms (same `id`) and with
#'   the same baseline.
#' @param contrast An [so_contrast()] object.
#' @param outcomes Outcomes. Default: those common to both fits.
#' @param name Contrast name stored in the result.
#' @param wild Add the wild cluster bootstrap p-value (clustered fits only)?
#'   Default `FALSE`.
#' @param B,type,seed Wild bootstrap settings, see [so_wild_cluster()].
#' @return Data frame with `Contrast`, `outcome`, `L_pair`, `L_joint`, `Gap`,
#'   `SE`, `z`, `p`, `sig`, `n_firms` and, with clusters, `SE_cluster`,
#'   `z_cluster`, `G`, `p_t` (CR1 with `t(G - 1)`) and, with `wild`, `p_wild`.
#' @examples
#' s <- so_sim(n = 1500, seed = 5, het = 0.5, complementarity = 0, weights = FALSE)
#' spec <- attr(s, "spec")
#' pw <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), controls = c("x1", "x2"))
#' jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm(), controls = c("x1", "x2"))
#' so_gap_test(pw, jt, so_contrast_superadditivity(3), name = "superadditivity")
#' @export
so_gap_test <- function(pair, joint, contrast, outcomes = intersect(pair$outcomes, joint$outcomes), name = "",
                        wild = FALSE, B = 999L, type = c("webb", "rademacher", "mammen"), seed = 1L) {
  stopifnot(inherits(pair, "so_ate"), inherits(joint, "so_ate"), inherits(contrast, "so_contrast"))
  type <- match.arg(type)
  if (!pair$method %in% c("dr", "dml")) stop("`pair` must be a pairwise so_ate() fit.", call. = FALSE)
  if (!identical(joint$method, "aipw_joint")) stop("`joint` must be an so_ate_joint() fit.", call. = FALSE)
  if (!identical(pair$baseline, joint$baseline) || !identical(contrast$baseline, pair$baseline))
    stop("The two fits and the contrast must share the baseline.", call. = FALSE)
  cf <- contrast$coef
  if (!all(names(cf) %in% pair$arms) || !all(names(cf) %in% joint$arms))
    stop("Both fits must contain all arms of the contrast.", call. = FALSE)
  clustered <- !is.null(pair$cluster) && !is.null(joint$cluster)
  if (!is.null(seed)) set.seed(seed)
  res <- list()
  for (o in outcomes) {
    Pp <- .contrast_parts(pair, cf, o); Pj <- .contrast_parts(joint, cf, o)
    Lp <- .contrast_estimate(pair, cf, o); Lj <- .contrast_estimate(joint, cf, o)
    if (is.null(Pp) || is.null(Pj) || is.na(Lp) || is.na(Lj)) next
    ids <- union(Pp$id, Pj$id)
    up <- Pp$u[match(ids, Pp$id)]; uj <- Pj$u[match(ids, Pj$id)]
    mp <- Pp$mass[match(ids, Pp$id)]; mj <- Pj$mass[match(ids, Pj$id)]
    up[is.na(up)] <- 0; uj[is.na(uj)] <- 0; mp[is.na(mp)] <- 0; mj[is.na(mj)] <- 0
    u <- up - uj; D <- Lp - Lj; se <- sqrt(sum(u^2))
    out <- data.frame(Contrast = name, outcome = o, L_pair = Lp, L_joint = Lj, Gap = D, SE = se, z = D / se,
                      p = 2 * stats::pnorm(-abs(D / se)), sig = so_stars(D / se), n_firms = length(ids),
                      stringsAsFactors = FALSE)
    if (clustered) {
      g <- pair$cluster[ids]; g[is.na(g)] <- joint$cluster[ids][is.na(g)]
      if (anyNA(g)) stop("Some firms of the fits have no cluster.", call. = FALSE)
      v <- .few_cluster(D, u, (mp + mj) / 2, g, 0, wild && clustered, B, type, 0.95)
      out$SE_cluster <- v[["SE_cluster"]]; out$z_cluster <- v[["z"]]; out$G <- v[["G"]]; out$p_t <- v[["p_t"]]
      if (wild) out$p_wild <- v[["p_wild"]]
    }
    res[[length(res) + 1]] <- out
  }
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  out
}
