#' Which WBES items were asked in which survey
#'
#' In treated files such as `ComprehData5`, an item that was not asked in a survey
#' wave was imputed (as "No" for yes/no items, or as the median), so it cannot be
#' told apart from a real answer. `wbes_mask_not_asked()` uses the shipped table
#' [wbes_availability] to set such values back to `NA`. `wbes_asked()` looks up
#' whether items were asked, and `wbes_coverage()` summarises the coverage of
#' items across surveys.
#'
#' @param data A data frame with `iso3` and `year` (see [wbes_prepare()]).
#' @param vars Columns to mask. Raw item codes (for example `"r2"`) and the
#'   derived `ComprehData5` names in [wbes_derived] (for example
#'   `"PerfIndMonitorg"`) are recognised. Default: every recognised column.
#' @param threshold An item counts as asked in a survey when at least this share
#'   of the survey's firms has a non-missing answer. Default `0.5`.
#' @param verbose Print a summary of what was masked. Default `TRUE`.
#' @return `wbes_mask_not_asked()`: `data` with masked values set to `NA` and the
#'   attribute `"mask_report"` (one row per column: values masked, surveys
#'   masked). `wbes_asked()`: logical vector. `wbes_coverage()`: a data frame
#'   with one row per item.
#' @details A derived column is treated as asked only when all of its source
#'   items were asked. Raw-file convention (verified on the Standardized Dataset):
#'   a question not asked is system missing, while negative codes (-9 don't know,
#'   -8 refusal, -7 does not apply) mean the question was asked.
#' @examples
#' d <- wbes_mask_not_asked(wbes_example, vars = c("PerfIndMonitorg", "C02Monitoring"))
#' attr(d, "mask_report")
#' wbes_asked("ge7", iso3 = "KEN", year = c(2018, 2025))
#' wbes_coverage(c("k6", "k7", "k8", "r2", "ge7"))
#' @export
wbes_mask_not_asked <- function(data, vars = NULL, threshold = 0.5, verbose = TRUE) {
  if (!all(c("iso3", "year") %in% names(data)))
    stop("`data` needs columns iso3 and year; run wbes_prepare() first.", call. = FALSE)
  src <- .source_items(names(data))
  if (is.null(vars)) vars <- names(src)
  unknown <- setdiff(vars, names(src))
  if (length(unknown))
    stop("Not a WBES item or derived variable: ", paste(unknown, collapse = ", "),
         call. = FALSE)
  rep <- data.frame(variable = vars, source_items = NA_character_, n_masked = 0L,
                    surveys_masked = 0L, stringsAsFactors = FALSE)
  for (j in seq_along(vars)) {
    v <- vars[j]
    items <- src[[v]]
    ok <- rep(TRUE, nrow(data))
    for (it in items) ok <- ok & wbes_asked(it, data$iso3, data$year, threshold)
    hit <- !ok & !is.na(data[[v]])
    data[[v]][!ok] <- NA
    rep$source_items[j] <- paste(items, collapse = "+")
    rep$n_masked[j] <- sum(hit)
    rep$surveys_masked[j] <- length(unique(.survey_key(data$iso3, data$year)[!ok]))
  }
  attr(data, "mask_report") <- rep
  if (verbose && any(rep$n_masked > 0)) {
    r <- rep[rep$n_masked > 0, ]
    message("Masked values of items not asked in a survey (set to NA):\n",
            paste(sprintf("  %-28s %8d values in %4d surveys", r$variable, r$n_masked,
                          r$surveys_masked), collapse = "\n"))
  }
  data
}

#' @rdname wbes_mask_not_asked
#' @param item A single raw item code, for example `"ge7"`.
#' @param iso3,year Vectors of ISO3 codes and survey years (recycled).
#' @export
wbes_asked <- function(item, iso3, year, threshold = 0.5) {
  stopifnot(length(item) == 1)
  a <- StratOrient::wbes_availability
  a <- a[a$item == item, ]
  share <- a$share_asked[match(.survey_key(iso3, year), .survey_key(a$iso3, a$year))]
  share[is.na(share)] <- 0
  share >= threshold
}

#' @rdname wbes_mask_not_asked
#' @param items Character vector of raw item codes.
#' @param by Optional grouping for `wbes_coverage()`: `"wb_region"` gives one row
#'   per item and region.
#' @export
wbes_coverage <- function(items, threshold = 0.5, by = NULL) {
  s <- StratOrient::wbes_surveys
  a <- StratOrient::wbes_availability
  grp <- if (is.null(by)) rep("all", nrow(s)) else s[[by]]
  out <- list()
  for (it in items) {
    asked <- wbes_asked(it, s$iso3, s$year, threshold)
    for (g in unique(grp)) {
      i <- grp == g
      yrs <- s$year[i & asked]
      out[[length(out) + 1]] <- data.frame(
        item = it, group = g,
        label = StratOrient::wbes_items$label[match(it, StratOrient::wbes_items$item)],
        surveys_asked = sum(i & asked), surveys = sum(i),
        share_surveys = round(mean(asked[i]), 3),
        firms_asked = sum(s$n_firms[i & asked]),
        economies = length(unique(s$iso3[i & asked])),
        first_year = if (length(yrs)) min(yrs) else NA_integer_,
        last_year = if (length(yrs)) max(yrs) else NA_integer_,
        stringsAsFactors = FALSE)
    }
  }
  out <- do.call(rbind, out)
  if (is.null(by)) out$group <- NULL
  out
}

## Source raw items of every recognised column name
.source_items <- function(cols) {
  raw <- unique(StratOrient::wbes_availability$item)
  der <- StratOrient::wbes_derived
  out <- list()
  for (v in cols) {
    if (v %in% der$name) {
      out[[v]] <- strsplit(der$items[match(v, der$name)], "+", fixed = TRUE)[[1]]
    } else if (v %in% raw) {
      out[[v]] <- v
    }
  }
  out
}
