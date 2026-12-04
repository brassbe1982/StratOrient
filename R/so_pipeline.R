#' Run the full orientation analysis for an index
#'
#' One call that runs, on one or more samples, everything the WBES
#' strategy-index series reports: weighted means and the dominance analysis,
#' DR and DML configuration effects (primary panel, and the interaction panel
#' when the design has one), the index's contrasts, regional heterogeneity,
#' DR/DML agreement, E-values, and the dominance rankings under alternative
#' weights. [so_write_tables()] writes the results with the series' file names.
#'
#' @param samples Named list of data frames (the first is the main sample; the
#'   second and third, when present, are compared in the heterogeneity tests).
#'   Each needs the configuration column (see [so_build()]) or the components.
#' @param spec An [so_index()] specification.
#' @param outcomes Outcome columns. Default `spec$settings$outcomes`.
#' @param weights Weight column. Default `"w"`.
#' @param alt_weights Alternative weight columns for the robustness of the
#'   dominance rankings. Default `spec$settings$alt_weights`.
#' @param methods Estimators, a subset of `c("dr", "dml")`.
#' @param binary,continuous Outcomes for the E-values. Defaults: the innovation
#'   outcomes `ProdServInnov` and `ProcessInnov` when present (binary) and
#'   `spec$settings$evalue_continuous` (continuous).
#' @param causal Run the causal estimators. Default `TRUE`; `FALSE` gives the
#'   descriptive and dominance results only (fast).
#' @param ... Passed to [so_ate()] (for example `learner`, `controls`).
#' @return An object of class `"so_results"`: a list with `dominance` (from
#'   [so_dominance_tables()]), `cells`, `correlations`, `effects` (all
#'   [so_ate()] fits), `estimates` (their results stacked), `contrasts`,
#'   `heterogeneity`, `interaction_heterogeneity`, `agreement`, `evalues`,
#'   `alt_weights` and `spec`.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"),
#'                  contrasts = list(`Three-way` = so_contrast_superadditivity(3)))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' d <- d[!is.na(d$FIN), ]
#' d$w <- d$wt_rs
#' res <- so_pipeline(list(Full = d, AFR = d[d$wb_region == "AFR", ],
#'                         Other = d[d$wb_region != "AFR", ]), spec,
#'                    outcomes = c("lnSales_usd", "sales_growth"), alt_weights = NULL,
#'                    learner = so_learner_lm(), controls = c("nyearsOper", "l1", "femOwner"),
#'                    factors = c(country = "CNTname"), top = 12)
#' res
#' head(res$estimates)
#' @export
so_pipeline <- function(samples, spec, outcomes = spec$settings$outcomes, weights = "w",
                        alt_weights = spec$settings$alt_weights, methods = c("dr", "dml"),
                        binary = NULL, continuous = spec$settings$evalue_continuous,
                        causal = TRUE, ...) {
  stopifnot(inherits(spec, "so_index"))
  if (!is.list(samples) || is.data.frame(samples) || is.null(names(samples)))
    stop("`samples` must be a named list of data frames.", call. = FALSE)
  if (is.null(outcomes)) stop("Give `outcomes`.", call. = FALSE)
  samples <- lapply(samples, function(d) if (spec$name %in% names(d)) d else so_build(d, spec))
  nm <- spec$name; main <- names(samples)[1]
  small <- if (is.null(spec$settings$small_cell)) 100L else spec$settings$small_cell
  sign_o <- if ("lnSales" %in% outcomes) "lnSales" else outcomes[1]
  dom <- so_dominance_tables(samples, spec, outcomes, weights = weights, sign_outcome = sign_o, small = small)
  cells <- do.call(rbind, lapply(names(samples), function(s) {
    cl <- so_cells(samples[[s]], spec, weights = weights, small = small); cl$group <- s; cl }))
  short <- spec$settings$outcome_short
  corr <- so_correlations(samples[[main]], c(unname(spec$components), outcomes),
                          labels = c(names(spec$components),
                                     if (length(short) == length(outcomes)) short else outcomes))
  res <- structure(list(spec = spec, samples = names(samples), outcomes = outcomes, dominance = dom,
                        cells = cells, correlations = corr), class = "so_results")
  ## alternative weights: rankings by MDS, CEI and PC1, and Pareto membership
  if (length(alt_weights)) {
    ## the primary weight is reported under its source name (e.g. wmedian for w)
    primary_w <- if (!is.null(spec$settings$weight) && spec$settings$weight %in% names(samples[[main]]))
      spec$settings$weight else weights
    res$alt_weights <- do.call(rbind, lapply(unique(c(primary_w, alt_weights)), function(wv) {
      do.call(rbind, lapply(names(samples), function(s) {
        d <- samples[[s]]; d[[".w_alt"]] <- d[[wv]]
        wm <- so_wmeans(d, spec, outcomes, weights = ".w_alt", small = small)
        mds <- so_mds(so_dominance(wm)); cei <- so_cei(wm)$CEI
        pc <- so_pca(wm, sign_outcome = sign_o)$PC1; pf <- so_pareto(wm)$frontier
        cf <- spec$configurations
        out <- data.frame(weight = wv, Sample = s, cfg = cf, MDS = unname(mds[cf]), CEI = unname(cei[cf]),
                          PC1 = unname(pc[cf]), Pareto = cf %in% pf, stringsAsFactors = FALSE)
        out$Rank_MDS <- rank(-out$MDS, ties.method = "min")
        out$Rank_CEI <- rank(-out$CEI, ties.method = "min")
        out$Rank_PC1 <- rank(-out$PC1, ties.method = "min")
        names(out)[3] <- nm
        out
      }))
    }))
  }
  if (!causal) return(res)
  ## causal effects
  fits <- list()
  panels <- c("primary", if (!is.null(spec$design$interaction)) "interaction")
  for (p in panels) for (s in names(samples)) for (m in methods)
    fits[[paste(p, m, s, sep = "|")]] <- so_ate(samples[[s]], spec, outcomes, method = m, panel = p,
                                               weights = weights, label = s, ...)
  res$effects <- fits
  res$estimates <- do.call(rbind, lapply(names(fits), function(k) {
    x <- fits[[k]]$results; p <- strsplit(k, "|", fixed = TRUE)[[1]]
    cbind(panel = p[1], Estimator = toupper(p[2]), sample = p[3], x, stringsAsFactors = FALSE)
  }))
  rownames(res$estimates) <- NULL
  ## contrasts
  co <- if (is.null(spec$contrast_outcomes)) outcomes else spec$contrast_outcomes
  if (length(spec$contrasts)) {
    res$contrasts <- do.call(rbind, lapply(names(spec$contrasts), function(cn) {
      cc <- spec$contrasts[[cn]]
      p <- if (identical(cc$baseline, fits[[1]]$baseline)) "primary" else "interaction"
      do.call(rbind, lapply(methods, function(m) do.call(rbind, lapply(names(samples), function(s)
        so_contrast_test(fits[[paste(p, m, s, sep = "|")]], cc, outcomes = co, name = cn)))))
    }))
  }
  ## heterogeneity between the second and third samples
  if (length(samples) >= 3) {
    s2 <- names(samples)[2]; s3 <- names(samples)[3]
    het <- function(p) do.call(rbind, lapply(methods, function(m) {
      h <- so_heterogeneity(fits[[paste(p, m, s2, sep = "|")]], fits[[paste(p, m, s3, sep = "|")]])
      cbind(Estimator = toupper(m), h, stringsAsFactors = FALSE)
    }))
    res$heterogeneity <- het("primary")
    if ("interaction" %in% panels) res$interaction_heterogeneity <- het("interaction")
  }
  ## DR/DML agreement on the main sample
  if (all(c("dr", "dml") %in% methods))
    res$agreement <- so_agreement(fits[[paste("primary", "dr", main, sep = "|")]],
                                  fits[[paste("primary", "dml", main, sep = "|")]])
  ## E-values: DML on every sample, DR on the main sample, DML on the interaction panel
  if (is.null(binary)) binary <- intersect(c("ProdServInnov", "ProcessInnov"), outcomes)
  if (length(binary) || length(continuous)) {
    ev <- list()
    if ("dml" %in% methods) for (s in names(samples))
      ev[[length(ev) + 1]] <- so_evalue(fits[[paste("primary", "dml", s, sep = "|")]], samples[[s]],
                                        binary = binary, continuous = continuous, weights = weights)
    if ("dr" %in% methods)
      ev[[length(ev) + 1]] <- so_evalue(fits[[paste("primary", "dr", main, sep = "|")]], samples[[main]],
                                        binary = binary, continuous = continuous, weights = weights)
    if ("interaction" %in% panels && "dml" %in% methods && !isFALSE(spec$settings$evalue_interaction)) {
      e <- so_evalue(fits[[paste("interaction", "dml", main, sep = "|")]], samples[[main]],
                     binary = binary, continuous = NULL, weights = weights)
      e$Estimator <- paste0("DML-", if (is.null(spec$settings$interaction_label)) "interaction" else
        spec$settings$interaction_label)
      ev[[length(ev) + 1]] <- e
    }
    res$evalues <- do.call(rbind, ev)
  }
  res
}

#' @export
print.so_results <- function(x, ...) {
  cat("<so_results> ", x$spec$name, ": samples ", paste(x$samples, collapse = ", "), "; outcomes ",
      paste(x$outcomes, collapse = ", "), "\n", sep = "")
  m <- x$dominance$mds
  cat("  MDS ranking (", x$samples[1], "): ", paste(m[[1]][1:min(3, nrow(m))], collapse = " > "), " ...\n", sep = "")
  if (!is.null(x$estimates)) cat("  ", nrow(x$estimates), " configuration effects (",
                                 paste(unique(x$estimates$Estimator), collapse = ", "), ")\n", sep = "")
  if (!is.null(x$contrasts)) cat("  contrasts: ", paste(unique(x$contrasts$Contrast), collapse = ", "), "\n", sep = "")
  if (!is.null(x$agreement)) cat(sprintf("  DR/DML sign agreement: %.1f%%\n", x$agreement$sign_agreement))
  invisible(x)
}

#' Write and compare result tables
#'
#' `so_write_tables()` writes the tables of an [so_pipeline()] result as CSV
#' files with the file and column names of the WBES strategy-index series, so
#' that existing manuscript builders can read them. `so_compare_tables()`
#' compares two folders of such tables (for example a new run against a
#' reference run), matching rows on their text columns and comparing the shared
#' numeric columns.
#'
#' @param res An [so_pipeline()] result.
#' @param dir Output folder (created if needed).
#' @return `so_write_tables()`: the written file paths, invisibly.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_outcomes(wbes_example), spec)
#' d <- d[!is.na(d$FIN), ]; d$w <- d$wt_rs
#' res <- so_pipeline(list(Full = d), spec, c("lnSales_usd", "sales_growth"),
#'                    alt_weights = NULL, causal = FALSE)
#' out <- file.path(tempdir(), "fin_tables")
#' so_write_tables(res, out)
#' so_compare_tables(out, out)[, c("file", "rows", "status")]
#' @export
so_write_tables <- function(res, dir) {
  stopifnot(inherits(res, "so_results"))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  nm <- res$spec$name; dm <- res$dominance; main <- res$samples[1]
  files <- character()
  w <- function(x, f, row.names = FALSE) {
    p <- file.path(dir, f); utils::write.csv(x, p, row.names = row.names); files <<- c(files, p)
  }
  ## Table 2: adoption by sample (n, unweighted and weighted percentages)
  cl <- res$cells
  t2 <- data.frame(cfg = res$spec$configurations, stringsAsFactors = FALSE)
  for (s in res$samples) t2[[paste0(s, "_n")]] <- cl$n[cl$group == s]
  for (s in res$samples) t2[[paste0(s, "_pct")]] <- 100 * cl$share[cl$group == s]
  for (s in res$samples) t2[[paste0(s, "_wpct")]] <- 100 * cl$wshare[cl$group == s]
  names(t2)[1] <- nm
  w(t2, "tab02_adoption.csv")
  wm <- dm$wmeans; wm$label <- NULL; wm$small <- NULL
  w(wm, "tab03_weighted_means_full.csv")
  if (!is.null(dm$wmeans_by_sample)) {
    wr <- dm$wmeans_by_sample; wr$label <- NULL; wr$small <- NULL
    w(wr, "tab09_weighted_means_regional.csv")
  }
  w(dm$mds, "tab04_mds.csv")
  w(dm$composite, "tab05_composite_indices.csv")
  cw <- dm$composite_weights; cw$pc1_evr <- attr(cw, "pc1_evr")[seq_len(nrow(cw))]
  w(cw, "tab05b_composite_weights.csv")
  w(dm$network, "tab06_network_centrality.csv")
  w(dm$network_sensitivity, "tab06b_network_sensitivity.csv")
  w(dm$pareto, "tab13_pareto_frontier.csv")
  w(dm$pairwise_first_outcome, "tabA1_pairwise_sales_diff.csv", row.names = TRUE)
  w(dm$wins, "tabA2_wins_breakdown.csv")
  w(round(res$correlations, 3), "tabA3_correlations.csv", row.names = TRUE)
  if (!is.null(res$alt_weights)) {
    w(res$alt_weights, "tabA4_alt_weights.csv")
    a <- res$alt_weights
    keys <- unique(a[, c("weight", "Sample")])
    top <- do.call(rbind, lapply(seq_len(nrow(keys)), function(j) {
      x <- a[a$weight == keys$weight[j] & a$Sample == keys$Sample[j], ]
      data.frame(weight = keys$weight[j], Sample = keys$Sample[j], top_MDS = x[[nm]][which.max(x$MDS)],
                 top_CEI = x[[nm]][which.max(x$CEI)], top_PC1 = x[[nm]][which.max(x$PC1)],
                 bottom_MDS = x[[nm]][which.min(x$MDS)], pareto = paste(x[[nm]][x$Pareto], collapse = ", "),
                 stringsAsFactors = FALSE)
    }))
    w(top, "tabA4_alt_weights_summary.csv")
  }
  if (!is.null(res$estimates)) {
    for (m in unique(res$estimates$Estimator)) {
      e <- res$estimates[res$estimates$panel == "primary" & res$estimates$Estimator == m, ]
      e <- e[, c(nm, "outcome", "ATE", "SE", "tstat", "n", "sample", "SE_design")]
      w(e, paste0(m, "_estimates_all_samples.csv"))
    }
    ei <- res$estimates[res$estimates$panel == "interaction", ]
    if (nrow(ei)) {
      ei <- data.frame(Estimator = ei$Estimator, Sample = ei$sample, ei[, c(nm, "outcome", "ATE", "SE", "tstat", "n")],
                       stringsAsFactors = FALSE)
      w(ei, "tab14_interaction_contrasts.csv")
    }
  }
  if (!is.null(res$contrasts)) w(res$contrasts, "tab11_contrasts.csv")
  if (!is.null(res$evalues)) w(res$evalues, "tab12_evalues.csv")
  if (!is.null(res$heterogeneity)) {
    h <- res$heterogeneity; names(h)[names(h) == "ATE_a"] <- "ATE_eur"; names(h)[names(h) == "ATE_b"] <- "ATE_mena"
    w(h, "tabB3_heterogeneity.csv")
  }
  if (!is.null(res$interaction_heterogeneity)) {
    h <- res$interaction_heterogeneity
    names(h)[names(h) == "ATE_a"] <- "ATE_eur"; names(h)[names(h) == "ATE_b"] <- "ATE_mena"
    w(h, "tab15_interaction_heterogeneity.csv")
  }
  if (!is.null(res$agreement))
    w(data.frame(sign_agreement_pct = res$agreement$sign_agreement, correlation = res$agreement$correlation),
      "agreement_dr_dml.csv")
  invisible(files)
}

#' @rdname so_write_tables
#' @param dir_new,dir_ref Folders with the new and the reference tables.
#' @param files File names to compare. Default: the CSV files present in both.
#'   A named vector compares files with different names: names are files in
#'   `dir_new`, values files in `dir_ref`. Significance-star columns (`sig*`) are
#'   never used to match rows.
#' @param tol Tolerance on absolute differences. Default `1e-8`.
#' @param rename Optional named character vector: column names in `dir_ref`
#'   mapped to the names used in `dir_new` (for example
#'   `c(ATE_111 = "ATE_joint")`).
#' @return `so_compare_tables()`: data frame with one row per file: rows
#'   compared, rows unmatched, numeric columns compared, maximum absolute
#'   difference, column with that difference, `missing_values` (values the new
#'   table lacks; a failure), `extra_values` (values the reference did not report;
#'   not a failure), and `status` (`PASS`, `FAIL` or `MISSING`).
#' @export
so_compare_tables <- function(dir_new, dir_ref, files = NULL, tol = 1e-8, rename = NULL) {
  if (is.null(files)) files <- intersect(list.files(dir_new, "\\.csv$"), list.files(dir_ref, "\\.csv$"))
  ref_files <- if (is.null(names(files))) files else unname(files)
  new_files <- if (is.null(names(files))) files else names(files)
  do.call(rbind, lapply(seq_along(new_files), function(j) {
    f <- new_files[j]; fr <- ref_files[j]
    if (!file.exists(file.path(dir_new, f)) || !file.exists(file.path(dir_ref, fr)))
      return(data.frame(file = fr, rows = NA_integer_, unmatched = NA_integer_, columns = NA_integer_,
                        max_abs_diff = NA_real_, worst_column = "", missing_values = NA_integer_,
                        extra_values = NA_integer_, status = "MISSING", stringsAsFactors = FALSE))
    a <- utils::read.csv(file.path(dir_new, f), check.names = FALSE, stringsAsFactors = FALSE)
    b <- utils::read.csv(file.path(dir_ref, fr), check.names = FALSE, stringsAsFactors = FALSE)
    if (!is.null(rename)) { k <- names(b) %in% names(rename); names(b)[k] <- rename[names(b)[k]] }
    names(a)[names(a) == ""] <- "row"; names(b)[names(b) == ""] <- "row"
    shared <- intersect(names(a), names(b))
    is_num <- function(x) is.numeric(x) || is.logical(x)
    keys <- shared[!vapply(b[shared], is_num, TRUE) & !grepl("^sig", shared)]
    vals <- shared[vapply(b[shared], is.numeric, TRUE) & vapply(a[shared], is.numeric, TRUE)]
    ka <- if (length(keys)) do.call(paste, c(a[keys], sep = "|")) else as.character(seq_len(nrow(a)))
    kb <- if (length(keys)) do.call(paste, c(b[keys], sep = "|")) else as.character(seq_len(nrow(b)))
    if (anyDuplicated(kb) || anyDuplicated(ka)) {   # ambiguous keys: compare in row order
      ka <- paste(ka, stats::ave(seq_along(ka), ka, FUN = seq_along))
      kb <- paste(kb, stats::ave(seq_along(kb), kb, FUN = seq_along))
    }
    m <- match(kb, ka)
    unmatched <- sum(is.na(m))
    d <- vapply(vals, function(v) {
      x <- abs(a[[v]][m] - b[[v]]); if (all(is.na(x))) 0 else max(x, na.rm = TRUE) }, 0)
    ## a value missing from the new table is a mismatch; a value the reference did
    ## not report (NA there) is counted as extra, not as a mismatch
    na_mismatch <- sum(vapply(vals, function(v) sum(is.na(a[[v]][m]) & !is.na(b[[v]])), 0))
    extra <- sum(vapply(vals, function(v) sum(!is.na(a[[v]][m]) & is.na(b[[v]])), 0))
    lg <- shared[vapply(b[shared], is.logical, TRUE)]
    lg_mis <- sum(vapply(lg, function(v) sum(a[[v]][m] != b[[v]], na.rm = TRUE), 0))
    md <- if (length(d)) max(d) else 0
    data.frame(file = fr, rows = nrow(b), unmatched = unmatched, columns = length(vals),
               max_abs_diff = md, worst_column = if (length(d) && md > 0) names(d)[which.max(d)] else "",
               missing_values = na_mismatch, extra_values = extra,
               status = if (unmatched == 0 && md <= tol && na_mismatch == 0 && lg_mis == 0) "PASS" else "FAIL",
               stringsAsFactors = FALSE)
  }))
}
