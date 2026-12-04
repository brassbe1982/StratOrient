#' Convert WBES monetary items to US dollars
#'
#' WBES monetary items (sales `d2`, sales three years ago `n3`, costs `n2*`,
#' investment `n5*`) are recorded in local currency. The harmonised dataset
#' harmonises definitions, not currencies, so levels must never be pooled across
#' economies before conversion. `wbes_to_usd()` divides each value by the official
#' exchange rate (local currency per US dollar, WDI `PA.NUS.FCRF`) of the fiscal
#' year it refers to, applies the survey-level corrections in [fx_survey_adjust]
#' (redenominations, surveys recorded in US dollars, unresolved units), and
#' optionally expresses the result in constant US dollars.
#'
#' @param data A data frame with `iso3` and `year` (see [wbes_prepare()]).
#' @param vars Monetary columns to convert. Default: every recognised monetary
#'   column present (raw codes such as `"d2"` or `ComprehData5` names such as
#'   `"Sales"`).
#' @param lag Named integer vector: years before the reference fiscal year that
#'   each variable refers to. Default 3 for `n3`/`Sales3` and 0 otherwise.
#' @param fx Exchange-rate table with columns `iso3`, `year`, `fx`. Default
#'   [fx_wdi].
#' @param fx_extra Optional data frame (`iso3`, `year`, `fx`) of rates that
#'   override or complete `fx` (for example rates missing from WDI).
#' @param adjust Survey corrections; default [fx_survey_adjust]. Use `NULL` to
#'   switch them off.
#' @param deflate Logical; express values in constant US dollars of `base_year`
#'   with the US GDP deflator ([us_deflator]). Default `TRUE`.
#' @param base_year Base year of constant dollars. Default 2015.
#' @param suffix Suffix of the new columns. Default `"_usd"`.
#' @param on_missing What to do when a rate is missing: `"stop"` (default) or
#'   `"na"` (set to `NA` with a warning).
#' @param fiscal_year `"survey"` (default): the reference fiscal year is the
#'   survey year minus 1 for every firm, as in the legacy studies. `"firm"`: use
#'   each firm's close year of its last completed fiscal year (`fy_col`, WBES item
#'   `a20y`) where it was asked in the survey and lies within two years before the
#'   survey year; otherwise, or when no rate exists for that year, fall back to the
#'   survey year minus 1.
#' @param fy_col Column with the firm's fiscal-year close year. Default `"a20y"`.
#' @param hypotheses Apply the leading hypotheses recorded in `adjust`
#'   (`hypothesis_action`, `hypothesis_factor`) instead of the exclusions, for
#'   sensitivity analysis only. Default `FALSE`.
#' @return `data` with one new column per variable and the attribute `"fx_log"`
#'   (one row per survey and variable: fiscal year, rate, correction applied,
#'   and with `fiscal_year = "firm"` the share of firms using their own fiscal
#'   year).
#' @details By default the reference fiscal year is the survey year minus 1 (the
#'   last complete fiscal year), as in the Enterprise Surveys productivity
#'   methodology (Francis et al., 2020). In the Standardized Dataset 70% of firms
#'   with a valid `a20y` closed their fiscal year in the survey year minus 1 and
#'   23% in the survey year, which `fiscal_year = "firm"` takes into account.
#'   Exclusions in `adjust` set the converted values to `NA`.
#' @examples
#' d <- wbes_to_usd(wbes_example, vars = c("Sales", "Sales3"))
#' summary(log(d$Sales_usd))
#' head(attr(d, "fx_log"))
#' @export
wbes_to_usd <- function(data, vars = NULL, lag = NULL, fx = StratOrient::fx_wdi,
                        fx_extra = NULL, adjust = StratOrient::fx_survey_adjust,
                        deflate = TRUE, base_year = 2015, suffix = "_usd",
                        on_missing = c("stop", "na"),
                        fiscal_year = c("survey", "firm"), fy_col = "a20y",
                        hypotheses = FALSE) {
  on_missing <- match.arg(on_missing)
  fiscal_year <- match.arg(fiscal_year)
  if (hypotheses && !is.null(adjust) && "hypothesis_action" %in% names(adjust)) {
    h <- !is.na(adjust$hypothesis_action)
    adjust$action[h] <- adjust$hypothesis_action[h]
    adjust$factor[h] <- adjust$hypothesis_factor[h]
  }
  if (!all(c("iso3", "year") %in% names(data)))
    stop("`data` needs columns iso3 and year; run wbes_prepare() first.", call. = FALSE)
  if (is.null(vars)) vars <- intersect(.monetary_items, names(data))
  if (!length(vars)) stop("No monetary columns found.", call. = FALSE)
  miss_cols <- setdiff(vars, names(data))
  if (length(miss_cols)) stop("Columns not found: ", paste(miss_cols, collapse = ", "),
                              call. = FALSE)
  lags <- stats::setNames(ifelse(vars %in% .lag3_items, 3L, 0L), vars)
  if (!is.null(lag)) lags[names(lag)] <- as.integer(lag)

  rates <- .rate_table(fx, fx_extra)
  defl <- StratOrient::us_deflator
  base <- defl$deflator[defl$year == base_year]
  if (deflate && length(base) != 1) stop("No US deflator for base_year ", base_year, call. = FALSE)

  key <- .survey_key(data$iso3, data$year)
  rate_of <- function(fy) rates$fx[match(.survey_key(data$iso3, fy), .survey_key(rates$iso3, rates$year))]
  ## firm-level close year of the last completed fiscal year
  own_fy <- rep(NA_integer_, nrow(data))
  if (fiscal_year == "firm") {
    if (!fy_col %in% names(data))
      stop("Column '", fy_col, "' not found (needed for fiscal_year = \"firm\").", call. = FALSE)
    y <- suppressWarnings(as.integer(data[[fy_col]]))
    asked <- if (fy_col == "a20y") wbes_asked("a20y", data$iso3, data$year) else TRUE
    ok <- asked & !is.na(y) & y >= as.integer(data$year) - 2L & y <= as.integer(data$year)
    own_fy[ok] <- y[ok]
  }
  log_rows <- list()
  for (v in vars) {
    fy <- as.integer(data$year) - 1L - lags[[v]]
    rate <- rate_of(fy)
    use_own <- rep(FALSE, nrow(data))
    if (fiscal_year == "firm") {
      fy_own <- own_fy - lags[[v]]
      r_own <- rate_of(fy_own)
      use_own <- !is.na(fy_own) & !is.na(r_own)
      fy[use_own] <- fy_own[use_own]
      rate[use_own] <- r_own[use_own]
    }
    value <- as.numeric(data[[v]])
    corr <- .apply_adjust(adjust, data$iso3, data$year, v, levels = TRUE)
    value <- value / corr$divide
    rate[corr$usd] <- 1
    excluded <- corr$exclude
    bad <- is.na(rate) & !excluded & !is.na(value)
    if (any(bad)) {
      msg <- paste0("No exchange rate for ", v, " in: ",
                    paste(unique(paste(data$iso3[bad], fy[bad])), collapse = ", "),
                    " (iso3 and fiscal year). Supply them with `fx_extra`.")
      if (on_missing == "stop") stop(msg, call. = FALSE) else warning(msg, call. = FALSE)
    }
    usd <- value / rate
    usd[excluded] <- NA
    if (deflate) usd <- usd * base / defl$deflator[match(fy, defl$year)]
    data[[paste0(v, suffix)]] <- usd
    first <- !duplicated(key)
    fy_s <- as.integer(data$year[first]) - 1L - lags[[v]]
    log_rows[[v]] <- data.frame(survey = key[first], variable = v,
                                fiscal_year = fy_s,
                                fx = rates$fx[match(.survey_key(data$iso3[first], fy_s),
                                                    .survey_key(rates$iso3, rates$year))],
                                divide_by = corr$divide[first],
                                recorded_usd = corr$usd[first], excluded = excluded[first],
                                share_own_fy = as.vector(tapply(use_own, key, mean)[key[first]]),
                                stringsAsFactors = FALSE)
  }
  attr(data, "fx_log") <- do.call(rbind, log_rows)
  rownames(attr(data, "fx_log")) <- NULL
  data
}

#' Real sales growth of WBES firms
#'
#' Annualised growth between sales three fiscal years ago (`n3`) and sales in the
#' last fiscal year (`d2`). Both are in the same local currency unit, so the ratio
#' is unit-free; with `real = TRUE` it is deflated with the economy's GDP deflator
#' (WDI `NY.GDP.DEFL.ZS`), which matters in high-inflation economies.
#'
#' @param data A data frame with `iso3` and `year`.
#' @param sales,sales3 Column names of current sales and sales three years ago.
#'   Defaults pick `Sales`/`d2` and `Sales3`/`n3`.
#' @param years Years between the two sales figures. Default 3.
#' @param type `"log"` (default, annualised log growth), `"rate"` (annualised
#'   compound rate) or `"symmetric"` (DHS growth `(d2 - n3) / ((d2 + n3) / 2)`,
#'   not annualised).
#' @param real Logical; deflate with the local GDP deflator. Default `TRUE`.
#' @param fx Table with `iso3`, `year`, `gdp_deflator`. Default [fx_wdi].
#' @param adjust Survey corrections; default [fx_survey_adjust].
#' @return Numeric vector of growth rates (proportions), `NA` where sales are
#'   missing or not positive, a deflator is missing, or the survey is excluded.
#' @examples
#' g <- wbes_sales_growth(wbes_example)
#' summary(g)
#' @export
wbes_sales_growth <- function(data, sales = NULL, sales3 = NULL, years = 3,
                              type = c("log", "rate", "symmetric"), real = TRUE,
                              fx = StratOrient::fx_wdi,
                              adjust = StratOrient::fx_survey_adjust) {
  type <- match.arg(type)
  if (is.null(sales)) sales <- .pick_col(data, c("Sales", "d2"))
  if (is.null(sales3)) sales3 <- .pick_col(data, c("Sales3", "n3"))
  if (is.null(sales) || is.null(sales3)) stop("Sales columns not found.", call. = FALSE)
  d2 <- as.numeric(data[[sales]])
  n3 <- as.numeric(data[[sales3]])
  ok <- !is.na(d2) & !is.na(n3) & d2 > 0 & n3 > 0
  ratio <- ifelse(ok, d2 / n3, NA_real_)
  if (real) {
    fy <- as.integer(data$year) - 1L
    us <- .apply_adjust(adjust, data$iso3, data$year, sales, levels = FALSE)$usd
    D <- function(y) {
      local <- fx$gdp_deflator[match(.survey_key(data$iso3, y), .survey_key(fx$iso3, fx$year))]
      usd <- StratOrient::us_deflator$deflator[match(y, StratOrient::us_deflator$year)]
      ifelse(us, usd, local)
    }
    ratio <- ratio / (D(fy) / D(fy - years))
  }
  excl <- .apply_adjust(adjust, data$iso3, data$year, sales3, levels = FALSE)$exclude |
    .apply_adjust(adjust, data$iso3, data$year, sales, levels = FALSE)$exclude
  ratio[excl] <- NA
  switch(type,
         log = log(ratio) / years,
         rate = ratio^(1 / years) - 1,
         symmetric = { r <- ratio; (r - 1) / ((r + 1) / 2) })
}

## Rates with user overrides
.rate_table <- function(fx, fx_extra) {
  stopifnot(all(c("iso3", "year", "fx") %in% names(fx)))
  r <- fx[!is.na(fx$fx), c("iso3", "year", "fx")]
  if (!is.null(fx_extra)) {
    stopifnot(all(c("iso3", "year", "fx") %in% names(fx_extra)))
    r <- r[!.survey_key(r$iso3, r$year) %in% .survey_key(fx_extra$iso3, fx_extra$year), ]
    r <- rbind(r, fx_extra[, c("iso3", "year", "fx")])
  }
  r
}

## Corrections applying to variable `v` in each row
.apply_adjust <- function(adjust, iso3, year, v, levels = TRUE) {
  n <- length(iso3)
  out <- list(divide = rep(1, n), usd = rep(FALSE, n), exclude = rep(FALSE, n))
  if (is.null(adjust) || !nrow(adjust)) return(out)
  item_ok <- adjust$items == v |
    (adjust$items == "monetary" & v %in% .monetary_items) |
    (adjust$items == "n3" & v %in% .lag3_items)
  a <- adjust[item_ok, , drop = FALSE]
  if (!levels && "levels_only" %in% names(a)) a <- a[!a$levels_only, , drop = FALSE]
  if (!nrow(a)) return(out)
  k <- match(.survey_key(iso3, year), .survey_key(a$iso3, a$year))
  hit <- !is.na(k)
  act <- a$action[k]
  out$divide[hit & act == "divide"] <- a$factor[k][hit & act == "divide"]
  out$usd[hit & act == "usd"] <- TRUE
  out$exclude[hit & act == "exclude"] <- TRUE
  out
}
