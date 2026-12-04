#' Standard firm performance outcomes and controls
#'
#' `wbes_outcomes()` builds the performance outcomes used by the package from a
#' WBES data frame (raw item codes or `ComprehData5` names); `wbes_controls()`
#' builds harmonised control variables. Items not asked in a survey are masked
#' first (see [wbes_mask_not_asked()]), so imputed answers never enter an outcome.
#'
#' @param data A data frame with `iso3` and `year` (see [wbes_prepare()]).
#' @param outcomes Outcomes to build; default all of those available:
#'   * `lnSales_usd`: log sales, constant `base_year` US dollars;
#'   * `sales_growth`: annualised real log sales growth over 3 years;
#'   * `lnLabProd_usd`: log sales per permanent full-time employee (constant USD);
#'   * `emp_growth`: annualised log growth of permanent full-time employees;
#'   * `capacity_util`: capacity utilisation, percent (manufacturing; 0 is
#'     treated as missing because `ComprehData5` zero-fills `f1`);
#'   * `export_share`: direct exports, percent of sales;
#'   * `product_innov`, `process_innov`: new product/service or process in the
#'     last 3 years (0/1).
#' @param mask Mask items not asked in each survey first. Default `TRUE`.
#' @param winsor Optional quantile pair for winsorising the growth outcomes within
#'   the data, for example `c(0.01, 0.99)`. Default `NULL` (none).
#' @param base_year,fx_extra Passed to [wbes_to_usd()].
#' @param on_missing Passed to [wbes_to_usd()]; default `"na"` so that surveys
#'   without an exchange rate get `NA` levels with a warning.
#' @return `data` with the outcome columns added (existing columns of the same
#'   name are overwritten).
#' @examples
#' d <- wbes_outcomes(wbes_example)
#' summary(d[, c("lnSales_usd", "sales_growth", "emp_growth")])
#' d <- wbes_controls(d)
#' head(d[, c("firm_age", "log_emp", "female_owner", "manager_exp", "sector")])
#' @export
wbes_outcomes <- function(data, outcomes = NULL, mask = TRUE, winsor = NULL,
                          base_year = 2015, fx_extra = NULL, on_missing = "na") {
  all_out <- c("lnSales_usd", "sales_growth", "lnLabProd_usd", "emp_growth",
               "capacity_util", "export_share", "product_innov", "process_innov")
  if (is.null(outcomes)) outcomes <- all_out
  bad <- setdiff(outcomes, all_out)
  if (length(bad)) stop("Unknown outcomes: ", paste(bad, collapse = ", "), call. = FALSE)

  col <- function(...) .pick_col(data, c(...))
  c_sales <- col("Sales", "d2"); c_sales3 <- col("Sales3", "n3")
  c_l1 <- col("l1"); c_l2 <- col("l2"); c_f1 <- col("CapcityUtilzation", "f1")
  c_d3c <- col("d3c"); c_h1 <- col("OutputInnov3y", "h1"); c_h5 <- col("ProcessInnov3y", "h5")
  used <- c(c_sales, c_sales3, c_l1, c_l2, c_f1, c_d3c, c_h1, c_h5)
  w <- data
  if (mask) {
    rec <- intersect(used, names(.source_items(used)))
    if (length(rec)) w <- wbes_mask_not_asked(w, vars = rec, verbose = FALSE)
  }
  num <- function(v) { x <- suppressWarnings(as.numeric(w[[v]])); x[x < 0] <- NA; x }
  yes <- function(v) {
    x <- suppressWarnings(as.numeric(w[[v]]))
    if (v %in% c("h1", "h5")) ifelse(x == 1, 1, ifelse(x == 2, 0, NA)) else ifelse(x %in% c(0, 1), x, NA)
  }
  win <- function(x) if (is.null(winsor)) x else as.numeric(so_winsorize(x, winsor))

  if (!is.null(c_sales) && any(c("lnSales_usd", "lnLabProd_usd") %in% outcomes)) {
    u <- wbes_to_usd(w, vars = c_sales, base_year = base_year, fx_extra = fx_extra,
                     on_missing = on_missing, suffix = "_usd")
    s_usd <- u[[paste0(c_sales, "_usd")]]
    s_usd[s_usd <= 0] <- NA
    if ("lnSales_usd" %in% outcomes) data$lnSales_usd <- log(s_usd)
    if ("lnLabProd_usd" %in% outcomes && !is.null(c_l1)) {
      emp <- num(c_l1); emp[emp <= 0] <- NA
      data$lnLabProd_usd <- log(s_usd / emp)
    }
  }
  if ("sales_growth" %in% outcomes && !is.null(c_sales) && !is.null(c_sales3))
    data$sales_growth <- win(wbes_sales_growth(w, c_sales, c_sales3))
  if ("emp_growth" %in% outcomes && !is.null(c_l1) && !is.null(c_l2)) {
    l1 <- num(c_l1); l2 <- num(c_l2)
    data$emp_growth <- win(ifelse(l1 > 0 & l2 > 0, log(l1 / l2) / 3, NA_real_))
  }
  if ("capacity_util" %in% outcomes && !is.null(c_f1)) {
    ## ComprehData5 zero-fills f1 where missing (it is asked of manufacturers only);
    ## genuine zeros are 0.14% of raw answers, so 0 is treated as missing.
    x <- num(c_f1); x[x <= 0 | x > 100] <- NA; data$capacity_util <- x
  }
  if ("export_share" %in% outcomes && !is.null(c_d3c)) {
    x <- num(c_d3c); x[x > 100] <- NA; data$export_share <- x
  }
  if ("product_innov" %in% outcomes && !is.null(c_h1)) data$product_innov <- yes(c_h1)
  if ("process_innov" %in% outcomes && !is.null(c_h5)) data$process_innov <- yes(c_h5)
  data
}

#' @rdname wbes_outcomes
#' @return `wbes_controls()`: `data` with `firm_age`, `log_emp`, `female_owner`,
#'   `manager_exp`, `sector`, `iso3` and `year` (those that can be built).
#' @export
wbes_controls <- function(data) {
  col <- function(...) .pick_col(data, c(...))
  num <- function(v) { x <- suppressWarnings(as.numeric(data[[v]])); x[x < 0] <- NA; x }
  if (!is.null(v <- col("nyearsOper"))) {
    data$firm_age <- num(v)
  } else if (!is.null(v <- col("b5"))) {
    a <- as.integer(data$year) - num(v); a[a < 0] <- NA; data$firm_age <- a
  }
  if (!is.null(v <- col("l1", "nFulTimEmplyLFY"))) data$log_emp <- log1p(num(v))
  if (!is.null(v <- col("femOwner"))) {
    data$female_owner <- num(v)
  } else if (!is.null(v <- col("b4"))) {
    x <- num(v); data$female_owner <- ifelse(x == 1, 1, ifelse(x == 2, 0, NA))
  }
  if (!is.null(v <- col("MangYrExpSect", "b7"))) data$manager_exp <- num(v)
  if (!is.null(v <- col("sector_MS", "stratificationsectorcodex", "a4a")))
    data$sector <- as.character(data[[v]])
  data
}
