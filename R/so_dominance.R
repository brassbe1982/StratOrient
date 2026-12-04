#' Weighted mean outcomes by configuration
#'
#' Weighted mean and standard error of each outcome within each configuration of
#' an orientation index. Standard errors use the Kish effective sample size,
#' `SE = sqrt(v / n_eff)` with `v` the weighted variance and
#' `n_eff = (sum w)^2 / sum w^2`, as in the WBES strategy-index series.
#'
#' @param data A data frame with the configuration column (see [so_build()]).
#' @param spec An [so_index()] specification.
#' @param outcomes Outcome columns.
#' @param weights Weight column. Default `"w"`; use `NULL` for unweighted means.
#' @param small Small-cell threshold used for the `small` flag. Default 100.
#' @return A data frame of class `"so_wmeans"`: one row per configuration with the
#'   index name column, `n`, `<outcome>_mean`, `<outcome>_se`, `label` and `small`.
#'   The attributes `spec` and `outcomes` are used by [so_dominance()].
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' wm <- so_wmeans(d, spec, c("lnSales_usd", "sales_growth"), weights = "wt_rs", small = 30)
#' wm[, 1:6]
#' @export
so_wmeans <- function(data, spec, outcomes, weights = "w", small = 100L) {
  stopifnot(inherits(spec, "so_index"))
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  miss <- setdiff(c(outcomes, weights), names(data))
  if (length(miss)) stop("Columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  w_all <- if (is.null(weights)) rep(1, nrow(data)) else as.numeric(data[[weights]])
  cfg <- as.character(data[[spec$name]])
  out <- data.frame(configuration = spec$configurations, stringsAsFactors = FALSE)
  names(out) <- spec$name
  out$n <- vapply(spec$configurations, function(s) sum(cfg == s, na.rm = TRUE), 0L)
  for (o in outcomes) {
    y <- suppressWarnings(as.numeric(data[[o]]))
    out[[paste0(o, "_mean")]] <- vapply(spec$configurations, function(s) {
      i <- which(cfg == s); .wt_mean(y[i], w_all[i]) }, 0)
    out[[paste0(o, "_se")]] <- vapply(spec$configurations, function(s) {
      i <- which(cfg == s); .wt_se(y[i], w_all[i]) }, 0)
  }
  out$label <- unname(spec$labels)
  out$small <- out$n < small
  rownames(out) <- NULL
  structure(out, class = c("so_wmeans", "data.frame"), spec = spec, outcomes = outcomes,
            small = small)
}

.wt_mean <- function(x, w) {
  ok <- !is.na(x) & !is.na(w)
  if (!any(ok)) return(NA_real_)
  stats::weighted.mean(x[ok], w[ok])
}
.wt_se <- function(x, w) {
  ok <- !is.na(x) & !is.na(w)
  if (sum(ok) < 2) return(NA_real_)
  x <- x[ok]; w <- w[ok]
  m <- stats::weighted.mean(x, w)
  v <- stats::weighted.mean((x - m)^2, w)
  sqrt(v / (sum(w)^2 / sum(w^2)))
}

#' Multidimensional dominance analysis of configurations
#'
#' Compares configurations on their weighted mean outcomes. `so_dominance()`
#' builds, for each outcome, the pairwise dominance matrix (`D[i, j] = 1` when
#' configuration `i` has a higher mean than `j`) with absolute and percentage
#' differences. From it:
#' * `so_mds()`: multidimensional dominance score, the share of pairwise wins over
#'   all outcomes, `MDS_s = sum_k sum_{j != s} D_sj / (K (N - 1))`;
#' * `so_wins()`: wins by outcome, total and MDS (Table A2 of the series);
#' * `so_pareto()`: configurations not Pareto-dominated (no other configuration is
#'   at least as good on every outcome and better on one);
#' * `so_cei()`: entropy-weighted composite index (outcome columns shifted to be
#'   positive, entropy weights `(1 - E_k) / sum (1 - E_k)`, min-max normalised
#'   outcomes);
#' * `so_pca()`: first principal component of the outcome means standardised with
#'   the population SD, signed so that the loading of `sign_outcome` is positive;
#' * `so_network()`: directed dominance graph (edge `i -> j` when `i` beats `j` on
#'   at least `threshold` outcomes) with out-degree, in-degree and eigenvector
#'   centrality; `so_network_sensitivity()` repeats it for several thresholds.
#'
#' @param wm Output of [so_wmeans()] (or a data frame with the index column and
#'   `<outcome>_mean` columns, with `spec` given).
#' @param outcomes Outcomes to use. Default: those of `wm`.
#' @param exclude Configurations to leave out (for example small cells). Default
#'   none, as in the original studies' tables, which flag small cells instead.
#' @return `so_dominance()`: an object of class `"so_dominance"`, a list with one
#'   element per outcome (`D`, `Delta`, `DeltaPct`, `vals`).
#' @references Pareto efficiency, entropy weighting and dominance networks as
#'   used in the WBES strategy-index series (see [so_legacy_indices()]).
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' wm <- so_wmeans(d, spec, c("lnSales_usd", "sales_growth", "emp_growth"),
#'                 weights = "wt_rs", small = 30)
#' dom <- so_dominance(wm)
#' so_mds(dom)
#' so_wins(dom)
#' so_pareto(wm)$frontier
#' so_cei(wm)$CEI
#' so_pca(wm, sign_outcome = "lnSales_usd")$PC1
#' so_network(dom)$centrality
#' @export
so_dominance <- function(wm, outcomes = attr(wm, "outcomes"), exclude = NULL) {
  spec <- attr(wm, "spec")
  cfg <- setdiff(as.character(wm[[spec$name]]), exclude)
  res <- lapply(outcomes, function(o) {
    vals <- stats::setNames(wm[[paste0(o, "_mean")]], wm[[spec$name]])[cfg]
    D <- outer(vals, vals, function(a, b) as.integer(a > b))
    Delta <- outer(vals, vals, "-")
    DeltaPct <- outer(vals, vals, function(a, b) ifelse(!is.na(b) & b != 0, (a - b) / abs(b) * 100, NA))
    dimnames(D) <- dimnames(Delta) <- dimnames(DeltaPct) <- list(cfg, cfg)
    list(D = D, Delta = Delta, DeltaPct = DeltaPct, vals = vals)
  })
  names(res) <- outcomes
  structure(res, class = "so_dominance", spec = spec, configurations = cfg)
}

#' @rdname so_dominance
#' @param dom Output of `so_dominance()`.
#' @return `so_mds()`: named numeric vector, sorted in decreasing order.
#' @export
so_mds <- function(dom) {
  cfg <- attr(dom, "configurations")
  wins <- stats::setNames(numeric(length(cfg)), cfg)
  for (o in names(dom)) {
    D <- dom[[o]]$D
    for (s in cfg) wins[s] <- wins[s] + sum(D[s, setdiff(cfg, s)], na.rm = TRUE)
  }
  sort(wins / (length(dom) * (length(cfg) - 1)), decreasing = TRUE)
}

#' @rdname so_dominance
#' @return `so_wins()`: data frame (index column, wins per outcome, `Total`,
#'   `MDS`), sorted by decreasing MDS.
#' @export
so_wins <- function(dom) {
  spec <- attr(dom, "spec"); cfg <- attr(dom, "configurations")
  out <- data.frame(configuration = cfg, stringsAsFactors = FALSE)
  names(out) <- spec$name
  for (o in names(dom)) out[[o]] <- vapply(cfg, function(s)
    sum(dom[[o]]$D[s, setdiff(cfg, s)], na.rm = TRUE), 0)
  out$Total <- rowSums(out[, names(dom), drop = FALSE])
  out$MDS <- out$Total / (length(dom) * (length(cfg) - 1))
  out <- out[order(-out$MDS), ]
  rownames(out) <- NULL
  out
}

#' @rdname so_dominance
#' @return `so_pareto()`: list with `frontier` and `dominated` (configuration
#'   codes, in standard order for the frontier).
#' @export
so_pareto <- function(wm, outcomes = attr(wm, "outcomes"), exclude = NULL) {
  spec <- attr(wm, "spec")
  cfg <- setdiff(as.character(wm[[spec$name]]), exclude)
  M <- vapply(outcomes, function(o) stats::setNames(wm[[paste0(o, "_mean")]], wm[[spec$name]])[cfg],
              numeric(length(cfg)))
  if (is.null(dim(M))) M <- matrix(M, nrow = length(cfg), dimnames = list(cfg, outcomes))
  dominated <- character(0)
  for (i in cfg) for (j in cfg) {
    if (i == j) next
    if (all(M[j, ] >= M[i, ], na.rm = TRUE) && any(M[j, ] > M[i, ], na.rm = TRUE)) {
      dominated <- union(dominated, i); break
    }
  }
  list(frontier = setdiff(cfg, dominated), dominated = dominated)
}

#' @rdname so_dominance
#' @return `so_cei()`: list with `CEI` (sorted), `weights`, `entropy`, `Y_raw`,
#'   `Y_norm`.
#' @export
so_cei <- function(wm, outcomes = attr(wm, "outcomes"), exclude = NULL) {
  Y <- .outcome_matrix(wm, outcomes, exclude)
  for (k in seq_len(ncol(Y))) if (min(Y[, k], na.rm = TRUE) < 0)
    Y[, k] <- Y[, k] - min(Y[, k], na.rm = TRUE) + 1e-6
  P <- sweep(Y, 2, colSums(Y), "/")
  P[P <= 0] <- 1e-10
  E <- -1 / log(nrow(Y)) * colSums(P * log(P))
  w <- (1 - E) / sum(1 - E)
  Yn <- apply(Y, 2, function(x) {
    r <- diff(range(x, na.rm = TRUE)); if (r == 0) rep(0, length(x)) else (x - min(x, na.rm = TRUE)) / r })
  if (is.null(dim(Yn))) Yn <- matrix(Yn, nrow = nrow(Y), dimnames = dimnames(Y))
  cei <- stats::setNames(as.vector(Yn %*% w), rownames(Y))
  list(CEI = sort(cei, decreasing = TRUE), weights = stats::setNames(w, outcomes),
       entropy = stats::setNames(E, outcomes), Y_raw = Y, Y_norm = Yn)
}

#' @rdname so_dominance
#' @param sign_outcome Outcome whose PC1 loading is made positive. Default: the
#'   first outcome.
#' @return `so_pca()`: list with `PC1` (sorted scores), `loadings`, `EVR`
#'   (explained variance ratios).
#' @export
so_pca <- function(wm, outcomes = attr(wm, "outcomes"), exclude = NULL,
                   sign_outcome = outcomes[1]) {
  Y <- .outcome_matrix(wm, outcomes, exclude)
  pop_sd <- function(x) sqrt(mean((x - mean(x))^2))
  Z <- sweep(sweep(Y, 2, colMeans(Y), "-"), 2, apply(Y, 2, pop_sd), "/")
  p <- stats::prcomp(Z, center = FALSE, scale. = FALSE)
  sg <- sign(p$rotation[sign_outcome, 1]); if (sg == 0) sg <- 1
  list(PC1 = sort(sg * p$x[, 1], decreasing = TRUE),
       loadings = stats::setNames(sg * p$rotation[, 1], outcomes),
       EVR = p$sdev^2 / sum(p$sdev^2))
}

#' @rdname so_dominance
#' @param threshold Minimum number of outcomes on which `i` must beat `j` for an
#'   edge `i -> j`. Default 2.
#' @return `so_network()`: list with `win_counts` (matrix), `edges` (data frame
#'   `from`, `to`, `weight`) and `centrality` (index column, `out_degree`,
#'   `in_degree`, `eigenvector`). Eigenvector centrality needs 'igraph' (directed,
#'   weighted by win counts, scaled to a maximum of 1, as in the series; `NA`
#'   without 'igraph', and 0 when igraph cannot compute it).
#' @export
so_network <- function(dom, threshold = 2L) {
  spec <- attr(dom, "spec"); cfg <- attr(dom, "configurations")
  W <- Reduce(`+`, lapply(dom, `[[`, "D"))
  idx <- which(W >= threshold, arr.ind = TRUE)
  el <- data.frame(from = cfg[idx[, 1]], to = cfg[idx[, 2]], weight = W[idx],
                   stringsAsFactors = FALSE)
  el <- el[el$from != el$to, ]
  out_deg <- vapply(cfg, function(s) sum(el$from == s), 0)
  in_deg <- vapply(cfg, function(s) sum(el$to == s), 0)
  eig <- rep(NA_real_, length(cfg))
  if (requireNamespace("igraph", quietly = TRUE)) {
    g <- igraph::graph_from_data_frame(el, directed = TRUE, vertices = cfg)
    eig <- tryCatch(suppressWarnings(unname(igraph::eigen_centrality(g, directed = TRUE)$vector)),
                    error = function(e) rep(0, length(cfg)))
    names(eig) <- igraph::V(g)$name
    eig <- eig[cfg]
  }
  cent <- data.frame(configuration = cfg, out_degree = unname(out_deg), in_degree = unname(in_deg),
                     eigenvector = unname(eig), stringsAsFactors = FALSE)
  names(cent)[1] <- spec$name
  cent <- cent[order(cent[[1]]), ]
  rownames(cent) <- rownames(el) <- NULL
  list(win_counts = W, edges = el, centrality = cent)
}

#' @rdname so_dominance
#' @param thresholds Thresholds for `so_network_sensitivity()`. Default `1:3`.
#' @return `so_network_sensitivity()`: data frame with out- and in-degree per
#'   threshold (columns `out_degree_>=k`, `in_degree_>=k`).
#' @export
so_network_sensitivity <- function(dom, thresholds = 1:3) {
  spec <- attr(dom, "spec")
  nets <- lapply(thresholds, function(k) so_network(dom, k)$centrality)
  out <- nets[[1]][, 1, drop = FALSE]
  for (i in seq_along(thresholds)) out[[paste0("out_degree_>=", thresholds[i])]] <- nets[[i]]$out_degree
  for (i in seq_along(thresholds)) out[[paste0("in_degree_>=", thresholds[i])]] <- nets[[i]]$in_degree
  out
}

#' Summary tables of the dominance analysis
#'
#' `so_dominance_tables()` runs the whole descriptive and dominance analysis on
#' one or more samples and returns the standard tables of the WBES strategy-index
#' series: weighted means (Table 3, Table 9), MDS by sample (Table 4), composite
#' indices (Table 5), network centrality and its threshold sensitivity (Table 6),
#' Pareto frontiers (Table 13), pairwise log-sales differences (Table A1) and wins
#' (Table A2).
#'
#' @param samples A named list of data frames, each with the configuration
#'   column (the first is the main sample, for example `"Full"`).
#' @param spec An [so_index()] specification.
#' @param outcomes Outcome columns.
#' @param weights Weight column. Default `"w"`.
#' @param sign_outcome Outcome whose PC1 loading is made positive. Default: the
#'   first outcome.
#' @param small Small-cell threshold. Default 100.
#' @return A list of data frames named `wmeans`, `wmeans_by_sample`, `mds`,
#'   `composite`, `composite_weights`, `network`, `network_sensitivity`,
#'   `pareto`, `pairwise_first_outcome` and `wins`, plus the objects `wm`, `dom`,
#'   `cei` and `pca` by sample.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' tabs <- so_dominance_tables(list(Full = d, AFR = d[d$wb_region == "AFR", ]), spec,
#'                             c("lnSales_usd", "sales_growth", "emp_growth"),
#'                             weights = "wt_rs", small = 30)
#' tabs$mds
#' tabs$composite
#' @export
so_dominance_tables <- function(samples, spec, outcomes, weights = "w",
                                sign_outcome = outcomes[1], small = 100L) {
  if (!is.list(samples) || is.null(names(samples)) || is.data.frame(samples))
    stop("`samples` must be a named list of data frames.", call. = FALSE)
  nm <- spec$name
  wm <- lapply(samples, so_wmeans, spec = spec, outcomes = outcomes, weights = weights, small = small)
  dom <- lapply(wm, so_dominance)
  mds <- lapply(dom, so_mds)
  cei <- lapply(wm, so_cei)
  pca <- lapply(wm, so_pca, sign_outcome = sign_outcome)
  main <- names(samples)[1]
  ## Table 4: MDS by sample, sorted by the main sample
  mds_tab <- data.frame(cfg = spec$configurations, Label = unname(spec$labels), stringsAsFactors = FALSE)
  for (s in names(samples)) mds_tab[[s]] <- round(mds[[s]][spec$configurations], 4)
  mds_tab <- mds_tab[order(-mds_tab[[main]]), ]
  names(mds_tab)[1] <- nm
  ## Table 5: composite indices (main sample)
  cc <- names(cei[[main]]$CEI)
  comp <- data.frame(cfg = cc, Label = unname(spec$labels[cc]),
                     Entropy_CEI = round(as.numeric(cei[[main]]$CEI), 4),
                     PCA_PC1 = round(unname(pca[[main]]$PC1[cc]), 4), stringsAsFactors = FALSE)
  comp$Rank <- rank(-comp$Entropy_CEI)
  comp <- comp[order(comp$Rank), ]
  names(comp)[1] <- nm
  cw <- data.frame(outcome = outcomes, entropy_weight = unname(cei[[main]]$weights),
                   entropy = unname(cei[[main]]$entropy), pc1_loading = unname(pca[[main]]$loadings))
  attr(cw, "pc1_evr") <- pca[[main]]$EVR
  ## Table 13: Pareto frontiers
  par <- do.call(rbind, lapply(names(samples), function(s) {
    p <- so_pareto(wm[[s]])
    data.frame(Region = s, Efficient = paste(p$frontier, collapse = ", "),
               Dominated = paste(p$dominated, collapse = ", "), stringsAsFactors = FALSE)
  }))
  wmr <- do.call(rbind, lapply(names(samples)[-1], function(s) {
    x <- as.data.frame(wm[[s]]); x$Region <- s; x }))
  rownames(comp) <- rownames(mds_tab) <- NULL
  list(wmeans = as.data.frame(wm[[main]]), wmeans_by_sample = wmr, mds = mds_tab,
       composite = comp, composite_weights = cw,
       network = so_network(dom[[main]])$centrality,
       network_sensitivity = so_network_sensitivity(dom[[main]]),
       pareto = par, pairwise_first_outcome = round(dom[[main]][[outcomes[1]]]$Delta, 3),
       wins = so_wins(dom[[main]]), wm = wm, dom = dom, cei = cei, pca = pca)
}

.outcome_matrix <- function(wm, outcomes, exclude) {
  spec <- attr(wm, "spec")
  cfg <- setdiff(as.character(wm[[spec$name]]), exclude)
  Y <- vapply(outcomes, function(o) stats::setNames(wm[[paste0(o, "_mean")]], wm[[spec$name]])[cfg],
              numeric(length(cfg)))
  if (is.null(dim(Y))) Y <- matrix(Y, nrow = length(cfg))
  dimnames(Y) <- list(cfg, outcomes)
  Y
}

#' Descriptive statistics and correlations
#'
#' `so_describe()` gives mean, standard deviation, median, minimum and maximum of
#' each variable (Table 1 of the series; unweighted). `so_correlations()` gives the
#' correlation matrix of index components and outcomes (Table A3).
#'
#' @param data A data frame.
#' @param vars Columns to describe.
#' @param labels Optional row labels, one per variable.
#' @param scale Optional numeric vector of divisors, one per variable (for
#'   example `1e6` for sales in millions). Default 1.
#' @return `so_describe()`: data frame with `Variable`, `Mean`, `SD`, `Median`,
#'   `Min`, `Max`, `N`.
#' @examples
#' so_describe(wbes_example, c("nyearsOper", "l1", "femOwner"))
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- wbes_outcomes(wbes_example)
#' d$LOAN01 <- as.integer(d$k8 == 1)
#' so_correlations(d, c("ChecAndORSavAccOwnshp", "OverDraftFacility", "LOAN01",
#'                      "lnSales_usd", "sales_growth"))
#' @export
so_describe <- function(data, vars, labels = vars, scale = 1) {
  scale <- rep_len(scale, length(vars))
  do.call(rbind, lapply(seq_along(vars), function(i) {
    x <- suppressWarnings(as.numeric(data[[vars[i]]])) / scale[i]
    data.frame(Variable = labels[i], Mean = mean(x, na.rm = TRUE), SD = stats::sd(x, na.rm = TRUE),
               Median = stats::median(x, na.rm = TRUE), Min = min(x, na.rm = TRUE),
               Max = max(x, na.rm = TRUE), N = sum(!is.na(x)), stringsAsFactors = FALSE)
  }))
}

#' @rdname so_describe
#' @param use Passed to [stats::cor()]. Default `"pairwise.complete.obs"`.
#' @return `so_correlations()`: correlation matrix.
#' @export
so_correlations <- function(data, vars, labels = vars, use = "pairwise.complete.obs") {
  X <- vapply(vars, function(v) suppressWarnings(as.numeric(data[[v]])), numeric(nrow(data)))
  C <- stats::cor(X, use = use)
  dimnames(C) <- list(labels, labels)
  C
}
