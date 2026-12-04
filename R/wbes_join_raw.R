#' Undo firm-level imputation using the raw file
#'
#' The treatment of `ComprehData5` replaced every missing or negative answer
#' (don't know, refusal, does not apply, not asked) with one median computed over
#' all surveys pooled, or with "No" for yes/no items, or with 0 for some items.
#' For sales (`d2`) this affects 8.7% of firms, which all received 17,279,000 in
#' whatever their local currency; for sales three years ago (`n3`) 18.3%; for
#' labour cost (`n2a`) 11.2%. `wbes_mask_imputed()` compares each value with the
#' raw Standardized Dataset and sets it to `NA` wherever a source item is missing
#' or negative in the raw file. It supersedes [wbes_mask_not_asked()], which
#' works at survey level and does not need the raw file.
#'
#' @param data A treated data frame with the firm identifier `by`.
#' @param raw The raw data (a data frame or a path for [wbes_read_standardized()]).
#'   Only the identifier and the needed source items are used.
#' @param vars Columns to check: raw item codes or derived names in
#'   [wbes_derived]. Default: every recognised column of `data`.
#' @param by Firm identifier. Default `"idstd"`.
#' @param verbose Print a summary. Default `TRUE`.
#' @return `data` with imputed values set to `NA` and the attribute
#'   `"imputed_report"` (values masked per column).
#' @examples
#' raw <- data.frame(idstd = wbes_example$idstd[1:4], d2 = c(5e6, -9, NA, 2e6))
#' m <- wbes_mask_imputed(wbes_example[1:4, ], raw, vars = "Sales")
#' m$Sales
#' attr(m, "imputed_report")
#' @export
wbes_mask_imputed <- function(data, raw, vars = NULL, by = "idstd", verbose = TRUE) {
  src <- .source_items(names(data))
  if (is.null(vars)) vars <- names(src)
  unknown <- setdiff(vars, names(src))
  if (length(unknown))
    stop("Not a WBES item or derived variable: ", paste(unknown, collapse = ", "), call. = FALSE)
  items <- unique(unlist(src[vars]))
  if (is.character(raw)) raw <- wbes_read_standardized(raw, prepare = FALSE)
  if (!by %in% names(data) || !by %in% names(raw))
    stop("Identifier '", by, "' must be in both `data` and `raw`.", call. = FALSE)
  miss <- setdiff(items, names(raw))
  if (length(miss)) stop("Source items not in `raw`: ", paste(miss, collapse = ", "), call. = FALSE)
  k <- match(data[[by]], raw[[by]])
  if (anyNA(k)) warning(sum(is.na(k)), " firms of `data` are not in `raw`; their values are kept.",
                        call. = FALSE)
  bad_item <- lapply(stats::setNames(items, items), function(it) {
    r <- suppressWarnings(as.numeric(raw[[it]]))[k]
    !is.na(k) & (is.na(r) | r < 0)
  })
  rep <- data.frame(variable = vars, source_items = NA_character_, n_masked = 0L,
                    stringsAsFactors = FALSE)
  for (j in seq_along(vars)) {
    v <- vars[j]
    bad <- Reduce(`|`, bad_item[src[[v]]])
    rep$source_items[j] <- paste(src[[v]], collapse = "+")
    rep$n_masked[j] <- sum(bad & !is.na(data[[v]]))
    data[[v]][bad] <- NA
  }
  attr(data, "imputed_report") <- rep
  if (verbose && any(rep$n_masked > 0)) {
    r <- rep[rep$n_masked > 0, ]
    message("Imputed values set to NA (missing or negative in the raw file):\n",
            paste(sprintf("  %-28s %8d", r$variable, r$n_masked), collapse = "\n"))
  }
  data
}

#' Bring raw WBES items into a treated data frame
#'
#' Some items needed for analysis are missing from, or wrongly derived in, the
#' treated file `ComprehData5`: the yes/no credit item `k8` is absent (its column
#' `LineCredORLoanFinInst` actually holds `k82`, see [wbes_derived]), and the
#' original sampling weight `wt` (needed for population weighting) was dropped.
#' `wbes_join_raw()` joins such items from the raw Standardized Dataset by the
#' firm identifier.
#'
#' @param data A data frame with the identifier column `by`.
#' @param raw The raw data: a data frame, or a path read with
#'   [wbes_read_standardized()] (for example `df.rda` or the `.dta` file).
#' @param items Raw item codes to join, for example `c("k8", "wt")`.
#' @param by Firm identifier. Default `"idstd"`.
#' @param recode_binary Recode yes/no items from 1/2 to 1/0 (negative codes and
#'   other values become `NA`). Default `TRUE`; the original values are kept in
#'   `<item>_code`.
#' @return `data` with the joined items. A joined item whose name already exists
#'   in `data` gets the suffix `_raw`. The attribute `"join_report"` gives the
#'   number of matched firms.
#' @examples
#' raw <- data.frame(idstd = wbes_example$idstd[1:5], k8 = c(1, 2, -9, 1, 2),
#'                   wt = c(10, 20, 5, 8, 12))
#' ex <- wbes_example[1:6, c("idstd", "CNTname", "year")]
#' j <- wbes_join_raw(ex, raw, items = c("k8", "wt"))
#' j[, c("idstd", "k8", "k8_code", "wt")]
#' @export
wbes_join_raw <- function(data, raw, items, by = "idstd", recode_binary = TRUE) {
  if (is.character(raw)) raw <- wbes_read_standardized(raw, prepare = FALSE)
  for (nm in c(by)) {
    if (!nm %in% names(data)) stop("Column '", nm, "' not found in `data`.", call. = FALSE)
    if (!nm %in% names(raw)) stop("Column '", nm, "' not found in `raw`.", call. = FALSE)
  }
  miss <- setdiff(items, names(raw))
  if (length(miss)) stop("Items not in `raw`: ", paste(miss, collapse = ", "), call. = FALSE)
  if (anyDuplicated(raw[[by]])) stop("`raw` has duplicated ", by, " values.", call. = FALSE)
  k <- match(data[[by]], raw[[by]])
  for (it in items) {
    x <- raw[[it]][k]
    x <- if (is.factor(x) || is.character(x)) as.character(x) else as.numeric(x)
    target <- if (it %in% names(data)) paste0(it, "_raw") else it
    ## yes/no item: positive codes are 1 and 2 only (stray codes such as 0 or
    ## negative "don't know" codes become NA)
    vals <- unique(stats::na.omit(suppressWarnings(as.numeric(raw[[it]]))))
    is_bin <- is.numeric(x) && any(vals == 1) && any(vals == 2) && all(vals[vals > 0] %in% c(1, 2))
    if (recode_binary && is_bin) {
      data[[paste0(target, "_code")]] <- x
      x <- ifelse(x == 1, 1, ifelse(x == 2, 0, NA_real_))
    }
    data[[target]] <- x
  }
  attr(data, "join_report") <- data.frame(items = paste(items, collapse = ", "),
                                          n = nrow(data), matched = sum(!is.na(k)))
  data
}
