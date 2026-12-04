#' Causal designs and contrasts for orientation indices
#'
#' `so_design()` records which configurations are compared: a primary panel
#' (baseline and arms) and, optionally, an interaction panel among firms sharing
#' a common component. `so_contrast()` records a linear contrast of configuration
#' effects. `so_contrast_superadditivity()` builds the standard complementarity
#' contrasts.
#'
#' @param type `"standard"`, `"alternative_baseline"` or `"rare_adoption"`.
#' @param baseline Baseline configuration of the primary panel.
#' @param arms Arms compared with the baseline (default: all other
#'   configurations).
#' @param interaction Optional list with `baseline` and `arms` of an interaction
#'   panel (for example firms holding an account in FIVI: baseline `"1_0_0"`,
#'   arms `"1_0_1"`, `"1_1_0"`, `"1_1_1"`).
#' @param K Number of components (needed when `arms` is not given).
#' @param rationale Free text.
#' @return `so_design()`: an object of class `"so_design"`.
#' @examples
#' so_design("alternative_baseline", baseline = "0_0_0", K = 3,
#'           interaction = list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1")))
#' so_contrast_superadditivity(3)
#' so_contrast_superadditivity(3, given = 1)
#' @export
so_design <- function(type = c("standard", "alternative_baseline", "rare_adoption"),
                      baseline = NULL, arms = NULL, interaction = NULL, K = NULL,
                      rationale = "") {
  type <- match.arg(type)
  if (is.null(baseline)) {
    if (is.null(K)) stop("Give `baseline` or `K`.", call. = FALSE)
    baseline <- so_configurations(K)[1]
  }
  if (is.null(K)) K <- length(strsplit(baseline, "_", fixed = TRUE)[[1]])
  cfg <- so_configurations(K)
  if (is.null(arms)) arms <- setdiff(cfg, baseline)
  if (!all(c(baseline, arms) %in% cfg)) stop("Unknown configuration codes.", call. = FALSE)
  if (!is.null(interaction)) {
    if (!all(c("baseline", "arms") %in% names(interaction)) ||
        !all(c(interaction$baseline, interaction$arms) %in% cfg))
      stop("`interaction` needs valid `baseline` and `arms`.", call. = FALSE)
  }
  structure(list(type = type, baseline = baseline, arms = arms, interaction = interaction,
                 K = K, rationale = rationale), class = "so_design")
}

#' @export
format.so_design <- function(x, ...) {
  s <- paste0(x$type, " (baseline ", x$baseline, ", ", length(x$arms), " arms)")
  if (!is.null(x$interaction))
    s <- paste0(s, " + interaction panel (baseline ", x$interaction$baseline, ", arms ",
                paste(x$interaction$arms, collapse = " "), ")")
  s
}

#' @export
print.so_design <- function(x, ...) {
  cat("<so_design> ", format(x), "\n", sep = "")
  if (nzchar(x$rationale)) cat(strwrap(x$rationale, prefix = "  "), sep = "\n")
  invisible(x)
}

#' @rdname so_design
#' @param coef Named numeric vector of contrast weights on configuration effects.
#' @param label Short description of the contrast.
#' @return `so_contrast()`: an object of class `"so_contrast"`.
#' @export
so_contrast <- function(coef, baseline, label = "") {
  if (!is.numeric(coef) || is.null(names(coef))) stop("`coef` must be a named numeric vector.", call. = FALSE)
  if (baseline %in% names(coef)) stop("The baseline cannot carry a weight (its effect is 0).", call. = FALSE)
  structure(list(coef = coef, baseline = baseline, label = label), class = "so_contrast")
}

#' @export
print.so_contrast <- function(x, ...) {
  terms <- paste0(ifelse(x$coef > 0, "+ ", "- "), ifelse(abs(x$coef) == 1, "", paste0(abs(x$coef), " ")),
                  "tau(", names(x$coef), ")")
  cat("<so_contrast> ", sub("^\\+ ", "", paste(terms, collapse = " ")), "  [vs ", x$baseline, "]\n", sep = "")
  if (nzchar(x$label)) cat("  ", x$label, "\n", sep = "")
  invisible(x)
}

#' @rdname so_design
#' @param given Optional index of a component held at 1: the contrast is then
#'   computed among firms with that component, relative to the configuration
#'   with only that component (the 2x2 interaction of FIVI, CO2MSI and GSVI for
#'   `K = 3`).
#' @return `so_contrast_superadditivity()`: an `so_contrast`. Without `given`:
#'   effect of the full configuration minus the sum of the single-component
#'   effects, relative to the no-component configuration
#'   (`tau(1_1_1) - tau(1_0_0) - tau(0_1_0) - tau(0_0_1)` for `K = 3`). With
#'   `given = 1` and `K = 3`: `tau(1_1_1) - tau(1_1_0) - tau(1_0_1)` relative to
#'   `"1_0_0"`.
#' @export
so_contrast_superadditivity <- function(K, given = NULL) {
  code <- function(on) paste(as.integer(seq_len(K) %in% on), collapse = "_")
  if (is.null(given)) {
    coef <- c(1, rep(-1, K))
    names(coef) <- c(code(seq_len(K)), vapply(seq_len(K), code, ""))
    so_contrast(coef, baseline = code(integer(0)),
                label = "superadditivity: full configuration minus the sum of single components")
  } else {
    stopifnot(given %in% seq_len(K), K >= 3)
    others <- setdiff(seq_len(K), given)
    coef <- c(1, rep(-1, length(others)))
    names(coef) <- c(code(seq_len(K)), vapply(others, function(k) code(c(given, k)), ""))
    so_contrast(coef, baseline = code(given),
                label = paste0("interaction among firms with component ", given,
                               ": full configuration minus pairs with component ", given))
  }
}

.check_contrast_codes <- function(cc, cfg) {
  if (!all(c(names(cc$coef), cc$baseline) %in% cfg))
    stop("Contrast uses unknown configuration codes.", call. = FALSE)
}

#' Configuration cell counts and design choice
#'
#' `so_cells()` counts firms (and weighted shares) in each configuration, by
#' group, and flags small cells. `so_choose_design()` recommends a causal design
#' from the cell counts, following the rules used in the WBES strategy-index
#' series:
#' * alternative baseline, when one component is near-universal or the
#'   no-component cell is small in some group: compare firms sharing the common
#'   component (baseline = that component alone);
#' * rare adoption, when three or more single or paired cells are small in the
#'   full sample: rank populated cells only and test interactions in the 2x2
#'   panel of the most common component;
#' * standard otherwise (baseline = no component), with an optional interaction
#'   panel when most firms adopt nothing.
#'
#' @param data A data frame with the configuration column (see [so_build()]).
#' @param spec An [so_index()] specification.
#' @param by Optional grouping column (for example `"Region2"`); a `"Full"` row
#'   is always included.
#' @param weights Optional weight column for weighted shares.
#' @param small Small-cell threshold. Default 100.
#' @return `so_cells()`: a data frame with `group`, `configuration`, `label`, `n`,
#'   `share`, `wshare` and `small`.
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_example, spec)
#' cells <- so_cells(d, spec, by = "wb_region", small = 30)
#' head(cells)
#' so_choose_design(cells, spec)
#' @export
so_cells <- function(data, spec, by = NULL, weights = NULL, small = 100L) {
  stopifnot(inherits(spec, "so_index"))
  if (!spec$name %in% names(data)) stop("Run so_build() first.", call. = FALSE)
  x <- factor(as.character(data[[spec$name]]), levels = spec$configurations)
  w <- if (is.null(weights)) rep(1, nrow(data)) else as.numeric(data[[weights]])
  groups <- list(Full = rep(TRUE, nrow(data)))
  if (!is.null(by)) for (g in sort(unique(stats::na.omit(as.character(data[[by]])))))
    groups[[g]] <- as.character(data[[by]]) %in% g
  out <- do.call(rbind, lapply(names(groups), function(g) {
    i <- groups[[g]] & !is.na(x)
    n <- as.vector(table(x[i]))
    ws <- vapply(spec$configurations, function(cf) sum(w[i & x == cf], na.rm = TRUE), 0)
    data.frame(group = g, configuration = spec$configurations, label = unname(spec$labels),
               n = n, share = n / sum(n), wshare = ws / sum(ws), small = n < small,
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  attr(out, "small") <- small
  out
}

#' @rdname so_cells
#' @param cells Output of `so_cells()`.
#' @param universal Adoption share above which a component counts as
#'   near-universal. Default 0.85.
#' @param none_share Share of no-component firms above which an interaction
#'   panel is suggested in the standard design. Default 0.70.
#' @return `so_choose_design()`: an [so_design()] object with the rationale.
#' @export
so_choose_design <- function(cells, spec, universal = 0.85, none_share = 0.70) {
  K <- spec$K
  cfg <- spec$configurations
  small <- attr(cells, "small"); if (is.null(small)) small <- 100L
  full <- cells[cells$group == "Full", ]
  none <- cfg[1]
  bits <- do.call(rbind, lapply(strsplit(cfg, "_", fixed = TRUE), as.integer))
  adopt <- vapply(seq_len(K), function(k) sum(full$n[bits[, k] == 1]) / sum(full$n), 0)
  names(adopt) <- names(spec$components)
  common <- which.max(adopt)
  single <- function(k) cfg[rowSums(bits) == 1 & bits[, k] == 1]
  inter <- if (K >= 3) {
    with_k <- cfg[bits[, common] == 1]
    list(baseline = single(common), arms = setdiff(with_k, single(common)))
  } else NULL
  none_small_groups <- unique(cells$group[cells$configuration == none & cells$small])
  partial <- cfg[rowSums(bits) > 0 & rowSums(bits) < K]
  n_small_partial <- sum(full$small[full$configuration %in% partial])
  share_none <- full$share[full$configuration == none]
  fmt <- function(z) paste0(round(100 * z, 1), "%")
  if (max(adopt) >= universal || length(none_small_groups)) {
    why <- paste0("Component ", names(adopt)[common], " is held by ", fmt(adopt[common]),
                  " of firms", if (length(none_small_groups))
                    paste0("; the no-component cell is small (< ", small, ") in: ",
                           paste(none_small_groups, collapse = ", ")) else "",
                  ". Compare firms with ", names(adopt)[common], " (baseline ", inter$baseline,
                  "); keep the ", none, " tables for comparability.")
    return(so_design("alternative_baseline", baseline = none, K = K, interaction = inter,
                     rationale = why))
  }
  if (n_small_partial >= 3) {
    why <- paste0(n_small_partial, " partial configurations have fewer than ", small,
                  " firms; ", fmt(share_none), " adopt nothing. Rank populated cells only;",
                  " test interactions among firms with ", names(adopt)[common], " (baseline ",
                  inter$baseline, ").")
    return(so_design("rare_adoption", baseline = none, K = K, interaction = inter, rationale = why))
  }
  why <- paste0("The no-component cell is large in every group (", fmt(share_none),
                " of firms); ", n_small_partial, " partial cell(s) are small and flagged.")
  if (share_none >= none_share && !is.null(inter))
    why <- paste0(why, " Most firms adopt nothing: an interaction panel among firms with ",
                  names(adopt)[common], " (baseline ", inter$baseline, ") is optional.")
  so_design("standard", baseline = none, K = K,
            interaction = if (share_none >= none_share) inter else NULL, rationale = why)
}
