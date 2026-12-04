#' Read WBES data files
#'
#' `wbes_read_standardized()` reads the WBES Standardized Dataset, either a treated
#' file such as `ComprehData5` (`.csv`, `.rda`/`.RData`, `.rds`) or a raw Stata file
#' (`.dta`). `wbes_read_gem()` reads the 2019-2020 Europe, Central Asia and MENA
#' extract with the Green Economy Module (`WBES_ECA_MENA_datF*.csv`). Both add the
#' survey identifiers of [wbes_prepare()].
#'
#' @param path Path to the data file.
#' @param select Optional character vector of columns to read (csv only; the
#'   identifier columns are always kept).
#' @param prepare Logical; add `iso3`, `survey` and `wb_region` with
#'   [wbes_prepare()]. Default `TRUE`.
#' @return A data frame.
#' @details Large csv files are read with 'data.table' when it is installed, and
#'   with [utils::read.csv()] otherwise; `.dta` files need 'haven'. Value labels of
#'   Stata files are removed, so that coded answers stay numeric (1 = yes, 2 = no,
#'   negative codes for don't know, refusal and does not apply).
#' @examples
#' f <- tempfile(fileext = ".csv")
#' utils::write.csv(wbes_example[1:20, ], f, row.names = FALSE)
#' d <- wbes_read_standardized(f)
#' head(d[, c("CNTname", "iso3", "year", "survey")])
#' @export
wbes_read_standardized <- function(path, select = NULL, prepare = TRUE) {
  d <- .read_any(path, select = select)
  if (prepare) d <- wbes_prepare(d)
  d
}

#' @rdname wbes_read_standardized
#' @export
wbes_read_gem <- function(path, select = NULL, prepare = TRUE) {
  d <- .read_any(path, select = select)
  if (prepare) d <- wbes_prepare(d)
  d
}

.read_any <- function(path, select = NULL) {
  if (!file.exists(path)) stop("File not found: ", path, call. = FALSE)
  ext <- tolower(tools::file_ext(path))
  if (ext == "csv") {
    if (!is.null(select)) select <- unique(c("CNTname", "year", select))
    if (requireNamespace("data.table", quietly = TRUE)) {
      d <- data.table::fread(path, select = select, showProgress = FALSE,
                             data.table = FALSE)
    } else {
      d <- utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
      if (!is.null(select)) d <- d[, intersect(select, names(d)), drop = FALSE]
    }
  } else if (ext %in% c("rda", "rdata")) {
    e <- new.env(parent = emptyenv())
    obj <- load(path, envir = e)
    if (length(obj) != 1) stop("The .rda file must contain exactly one object.", call. = FALSE)
    d <- as.data.frame(get(obj, envir = e))
  } else if (ext == "rds") {
    d <- as.data.frame(readRDS(path))
  } else if (ext == "dta") {
    .need("haven", "to read Stata files")
    d <- as.data.frame(haven::zap_labels(haven::read_dta(path)))
    ## haven >= 2.6.0 also attaches a "haven_meta" object to each column: drop it so
    ## that the columns are plain vectors, as with earlier haven versions
    d[] <- lapply(d, function(z) { attr(z, "haven_meta") <- NULL; z })
  } else {
    stop("Unsupported file type: .", ext, call. = FALSE)
  }
  ## drop the unnamed row-index column written by write.csv()
  drop <- names(d) %in% c("", "V1", "...1", "X1", "X") &
    vapply(d, function(z) is.numeric(z) && identical(as.numeric(z), as.numeric(seq_along(z))), TRUE)
  d[, !drop, drop = FALSE]
}

#' Add survey identifiers to WBES data
#'
#' Maps the country names used in WBES files to ISO3 codes (five economies appear
#' under two spellings in the Standardized Dataset), and adds the survey key
#' `survey` (`"ISO3_YEAR"`) and the WBES region.
#'
#' @param data A data frame with a country-name column and a survey-year column.
#' @param country Name of the country column. Default `"CNTname"`.
#' @param year Name of the survey-year column. Default `"year"`.
#' @return `data` with integer `year` and the columns `iso3`, `survey` and
#'   `wb_region` (AFR, EAP, ECA, LAC, MNA, SAR or NA for North America).
#' @examples
#' d <- data.frame(CNTname = c("Saudi Arabia", "SaudiArabia", "Kenya"),
#'                 year = c(2022, 2022, 2018))
#' wbes_prepare(d)
#' @export
wbes_prepare <- function(data, country = "CNTname", year = "year") {
  if (!country %in% names(data)) stop("Column '", country, "' not found.", call. = FALSE)
  if (!year %in% names(data)) stop("Column '", year, "' not found.", call. = FALSE)
  nm <- trimws(as.character(data[[country]]))
  data[[year]] <- as.integer(as.character(data[[year]]))
  data$iso3 <- wbes_iso3(nm)
  data$survey <- .survey_key(data$iso3, data[[year]])
  cc <- StratOrient::wbes_countries
  data$wb_region <- cc$wb_region[match(data$iso3, cc$iso3)]
  data
}

#' Convert WBES country names to ISO3 codes
#'
#' @param x Character vector of country names as spelled in WBES files.
#' @return Character vector of ISO3 codes. Names not in [wbes_countries] are
#'   matched with 'countrycode' when it is installed; otherwise an error lists them.
#' @examples
#' wbes_iso3(c("Kosovo", "West Bank And Gaza", "DominicanRepublic"))
#' @export
wbes_iso3 <- function(x) {
  cc <- StratOrient::wbes_countries
  x <- trimws(as.character(x))
  out <- cc$iso3[match(x, cc$raw_name)]
  miss <- unique(x[is.na(out) & !is.na(x)])
  if (length(miss)) {
    if (requireNamespace("countrycode", quietly = TRUE)) {
      add <- suppressWarnings(countrycode::countrycode(miss, "country.name", "iso3c"))
      out[is.na(out)] <- add[match(x[is.na(out)], miss)]
      miss <- miss[is.na(add)]
    }
    if (length(miss))
      stop("Unknown country names: ", paste(miss, collapse = ", "), call. = FALSE)
  }
  out
}
