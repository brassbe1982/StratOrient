#' Define a strategic-orientation index
#'
#' An orientation index combines `K` binary strategy components into `2^K`
#' mutually exclusive configurations, coded by their bits in component order
#' (for `K = 3`: `"0_0_0"`, `"0_0_1"`, ..., `"1_1_1"`; the first component is the
#' leftmost bit). `so_index()` stores the definition; [so_build()] creates the
#' configuration variable in a data set.
#'
#' @param name Index name, also the name of the configuration column created by
#'   [so_build()], for example `"FIVI"`.
#' @param components Named character vector: short component names (used in
#'   labels and contrasts) mapped to data columns, in bit order, for example
#'   `c(CSAO = "ChecAndORSavAccOwnshp", OF = "OverDraftFacility")`. `K >= 2`.
#' @param labels Optional named character vector of configuration labels, named
#'   by configuration code. Default: built from the component names (`"None"`,
#'   `"CSAO only"`, `"CSAO + OF"`, ...).
#' @param source `"columns"` (default): components are columns of the data.
#'   `"code_digits"`: only the coded index (`code_col`) is in the data and the
#'   components are read from its digits.
#' @param code_col Column holding a pre-computed configuration code (`"1_0_1"`).
#'   With `source = "columns"`, it is checked against the components when present.
#'   Default `name`.
#' @param check_cols Optional named character vector: component short name mapped
#'   to a second column that must agree with it for every firm (for example
#'   `c(POLT = "WebOrAPP")` in SGPII).
#' @param design Optional original or chosen design, from [so_design()].
#' @param contrasts Optional named list of contrasts, from [so_contrast()].
#' @param contrast_outcomes Outcomes on which the contrasts are tested (default:
#'   all outcomes).
#' @param linked_outcomes Outcomes mechanically linked to the components (for
#'   example innovation when a component is R&D); reported but not used for
#'   rankings.
#' @param settings Optional list of analysis settings (outcomes, controls,
#'   weights, samples, ...), used by the legacy specifications.
#' @param description,reference Free text: what the index measures, and the
#'   source article.
#' @return An object of class `"so_index"`.
#' @examples
#' fin <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                          LOAN = "loan"))
#' fin
#' so_configurations(3)
#' @export
so_index <- function(name, components, labels = NULL, source = c("columns", "code_digits"),
                     code_col = name, check_cols = NULL, design = NULL, contrasts = NULL,
                     contrast_outcomes = NULL, linked_outcomes = NULL, settings = list(),
                     description = "", reference = "") {
  source <- match.arg(source)
  stopifnot(is.character(name), length(name) == 1, nzchar(name))
  if (!is.character(components) || is.null(names(components)) || any(!nzchar(names(components))))
    stop("`components` must be a named character vector (short name = column).", call. = FALSE)
  K <- length(components)
  if (K < 2) stop("An index needs at least 2 components.", call. = FALSE)
  if (anyDuplicated(names(components))) stop("Component short names must be unique.", call. = FALSE)
  cfg <- so_configurations(K)
  if (is.null(labels)) {
    labels <- vapply(cfg, function(z) {
      on <- names(components)[strsplit(z, "_", fixed = TRUE)[[1]] == "1"]
      if (!length(on)) "None" else if (length(on) == 1) paste(on, "only") else paste(on, collapse = " + ")
    }, "")
  }
  if (!setequal(names(labels), cfg))
    stop("`labels` must be named by the ", length(cfg), " configuration codes.", call. = FALSE)
  if (!is.null(check_cols) && !all(names(check_cols) %in% names(components)))
    stop("`check_cols` must be named by component short names.", call. = FALSE)
  if (!is.null(design) && !inherits(design, "so_design"))
    stop("`design` must come from so_design().", call. = FALSE)
  if (!is.null(contrasts)) {
    if (!is.list(contrasts) || !all(vapply(contrasts, inherits, TRUE, "so_contrast")))
      stop("`contrasts` must be a list of so_contrast() objects.", call. = FALSE)
    for (cc in contrasts) .check_contrast_codes(cc, cfg)
  }
  structure(list(name = name, components = components, K = K, configurations = cfg,
                 labels = labels[cfg], source = source, code_col = code_col,
                 check_cols = check_cols, design = design, contrasts = contrasts,
                 contrast_outcomes = contrast_outcomes, linked_outcomes = linked_outcomes,
                 settings = settings, description = description, reference = reference),
            class = "so_index")
}

#' Configuration codes of a K-component index
#'
#' @param K Number of components.
#' @return Character vector of the `2^K` codes in standard order (binary
#'   counting, first component = leftmost bit).
#' @examples
#' so_configurations(2)
#' @export
so_configurations <- function(K) {
  stopifnot(K >= 1, K <= 12)
  vapply(0:(2^K - 1), function(i) paste(rev(as.integer(intToBits(i))[1:K]), collapse = "_"), "")
}

#' @export
print.so_index <- function(x, ...) {
  cat("<so_index> ", x$name, ": ", x$K, " components, ", length(x$configurations),
      " configurations\n", sep = "")
  if (nzchar(x$description)) cat(strwrap(x$description, prefix = "  "), sep = "\n")
  cat("  Components (bit order):\n")
  for (i in seq_len(x$K)) cat(sprintf("    %d. %-8s <- %s\n", i, names(x$components)[i],
                                      x$components[i]))
  if (x$source == "code_digits") cat("  Components decoded from the digits of '", x$code_col, "'\n", sep = "")
  if (!is.null(x$design)) cat("  Design: ", format(x$design), "\n", sep = "")
  if (length(x$contrasts))
    cat("  Contrasts: ", paste(names(x$contrasts), collapse = ", "), "\n", sep = "")
  if (nzchar(x$reference)) cat(strwrap(paste("Reference:", x$reference), prefix = "  "), sep = "\n")
  invisible(x)
}

#' Build the configuration variable of an orientation index
#'
#' Creates the configuration factor (levels in standard order) and, for
#' `source = "code_digits"`, the component columns. Components coded 0/1 are used
#' as they are; WBES yes/no items coded 1/2 are recoded to 1/0; any other value
#' (for example negative "don't know" codes) gives `NA`.
#'
#' @param data A data frame.
#' @param spec An [so_index()] specification.
#' @param check Check consistency with a stored code (`code_col`) and with
#'   `check_cols`. Default `TRUE`; a mismatch is an error.
#' @param require_asked For WBES Standardized Dataset items: set the index to `NA`
#'   in surveys where a component was not asked (see [wbes_asked()]). Needs `iso3`
#'   and `year`; components that are not WBES items are ignored. Default `TRUE`.
#' @return `data` with the configuration column `spec$name` (a factor) and the
#'   attribute `"so_build"` (number of firms coded, consistency checks).
#' @examples
#' spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
#'                           LOAN = "k8"))
#' d <- so_build(wbes_example, spec)
#' table(d$FIN, useNA = "ifany")
#' @export
so_build <- function(data, spec, check = TRUE, require_asked = TRUE) {
  stopifnot(inherits(spec, "so_index"))
  comp <- spec$components
  if (spec$source == "code_digits") {
    if (!spec$code_col %in% names(data))
      stop("Code column '", spec$code_col, "' not found.", call. = FALSE)
    code <- as.character(data[[spec$code_col]])
    ok <- !is.na(code) & grepl(paste0("^[01](_[01]){", spec$K - 1, "}$"), code)
    if (any(!ok & !is.na(code)))
      stop("Values of '", spec$code_col, "' are not ", spec$K, "-digit configuration codes.",
           call. = FALSE)
    bits <- matrix(NA_integer_, nrow(data), spec$K)
    bits[ok, ] <- do.call(rbind, lapply(strsplit(code[ok], "_", fixed = TRUE), as.integer))
    for (k in seq_len(spec$K)) data[[comp[k]]] <- bits[, k]
  } else {
    miss <- setdiff(comp, names(data))
    if (length(miss)) stop("Component columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  }
  bits <- vapply(comp, function(v) .as01(data[[v]]), numeric(nrow(data)))
  if (is.null(dim(bits))) bits <- matrix(bits, nrow = nrow(data))
  if (require_asked && all(c("iso3", "year") %in% names(data))) {
    src <- .source_items(comp)
    for (v in names(src)) for (it in src[[v]])
      bits[!wbes_asked(it, data$iso3, data$year), match(v, comp)] <- NA
  }
  code <- apply(bits, 1, function(b) if (anyNA(b)) NA_character_ else paste(b, collapse = "_"))
  rep <- list(n = nrow(data), n_coded = sum(!is.na(code)))
  if (check && spec$source == "columns" && spec$code_col %in% names(data) &&
      spec$code_col != spec$name) {
    stored <- as.character(data[[spec$code_col]])
    both <- !is.na(code) & !is.na(stored)
    rep$share_consistent <- mean(code[both] == stored[both])
    if (rep$share_consistent < 1)
      stop(sprintf("Components disagree with '%s' for %.2f%% of firms.", spec$code_col,
                   100 * (1 - rep$share_consistent)), call. = FALSE)
  } else if (check && spec$source == "columns" && spec$name %in% names(data)) {
    stored <- as.character(data[[spec$name]])
    both <- !is.na(code) & !is.na(stored)
    rep$share_consistent <- if (any(both)) mean(code[both] == stored[both]) else NA_real_
    if (isTRUE(rep$share_consistent < 1))
      stop(sprintf("Components disagree with the stored '%s' for %.2f%% of firms.", spec$name,
                   100 * (1 - rep$share_consistent)), call. = FALSE)
  }
  if (check && !is.null(spec$check_cols)) {
    for (s in names(spec$check_cols)) {
      a <- bits[, match(s, names(comp))]
      b <- .as01(data[[spec$check_cols[[s]]]])
      both <- !is.na(a) & !is.na(b)
      if (any(a[both] != b[both]))
        stop("Component ", s, " disagrees with column '", spec$check_cols[[s]], "' for ",
             sum(a[both] != b[both]), " firms.", call. = FALSE)
    }
    rep$check_cols <- "agree"
  }
  data[[spec$name]] <- factor(code, levels = spec$configurations)
  attr(data, "so_build") <- rep
  data
}

## 0/1 coding: 0/1 kept; WBES 1 = yes / 2 = no recoded; anything else NA
.as01 <- function(x) {
  x <- suppressWarnings(as.numeric(as.character(x)))
  v <- unique(x[!is.na(x) & x >= 0])
  if (length(v) && all(v %in% c(1, 2)) && any(v == 2)) return(ifelse(x == 1, 1, ifelse(x == 2, 0, NA)))
  ifelse(x %in% c(0, 1), x, NA)
}
