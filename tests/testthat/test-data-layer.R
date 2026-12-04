test_that("wbes_prepare maps duplicate spellings to one survey", {
  d <- data.frame(CNTname = c("Saudi Arabia", "SaudiArabia", "Kosovo"), year = c("2022", "2022", "2019"))
  p <- wbes_prepare(d)
  expect_equal(p$iso3, c("SAU", "SAU", "XKX"))
  expect_equal(p$survey[1], p$survey[2])
  expect_type(p$year, "integer")
  expect_error(wbes_iso3("Atlantis"), "Unknown country")
})

test_that("not-asked items are masked, asked items are kept", {
  m <- wbes_mask_not_asked(wbes_example, vars = c("PerfIndMonitorg", "C02Monitoring", "Sales"),
                           verbose = FALSE)
  pre2018 <- m$year < 2018
  expect_true(all(is.na(m$PerfIndMonitorg[pre2018])))
  expect_true(all(is.na(m$C02Monitoring[m$year < 2021])))
  expect_false(anyNA(m$Sales))
  rep <- attr(m, "mask_report")
  expect_equal(rep$n_masked[rep$variable == "Sales"], 0L)
  expect_gt(rep$n_masked[rep$variable == "C02Monitoring"], 0L)
  expect_error(wbes_mask_not_asked(wbes_example, vars = "notanitem"), "Not a WBES item")
})

test_that("currency conversion follows the fiscal year and the corrections", {
  d <- data.frame(iso3 = c("KEN", "BLR", "LBR", "KHM", "GHA"),
                  year = c(2018L, 2013L, 2017L, 2013L, 2013L),
                  Sales = c(1e6, 2e9, 80000, 1e5, 5e5))
  u <- wbes_to_usd(d, vars = "Sales", deflate = FALSE)
  r <- function(i, y) fx_wdi$fx[fx_wdi$iso3 == i & fx_wdi$year == y]
  expect_equal(u$Sales_usd[1], 1e6 / r("KEN", 2017))
  expect_equal(u$Sales_usd[2], 2e9 / 1e4 / r("BLR", 2012))   # redenomination
  expect_equal(u$Sales_usd[3], 80000)                        # recorded in USD
  expect_true(is.na(u$Sales_usd[4]))                          # excluded survey
  expect_equal(u$Sales_usd[5], 5e5 / r("GHA", 2012))          # no correction
  ## lag-3 items use the rate three years earlier
  u3 <- wbes_to_usd(data.frame(iso3 = "KEN", year = 2018L, Sales3 = 1e6), deflate = FALSE)
  expect_equal(u3$Sales3_usd, 1e6 / r("KEN", 2014))
  ## constant dollars
  ud <- wbes_to_usd(d[1, ], vars = "Sales", base_year = 2017)
  expect_equal(ud$Sales_usd, u$Sales_usd[1])
})

test_that("missing rates stop unless supplied", {
  d <- data.frame(iso3 = "KEN", year = 2028L, Sales = 1e8)   # fiscal 2027: no rate
  expect_error(wbes_to_usd(d, vars = "Sales", deflate = FALSE), "No exchange rate")
  expect_warning(x <- wbes_to_usd(d, vars = "Sales", deflate = FALSE, on_missing = "na"),
                 "No exchange rate")
  expect_true(is.na(x$Sales_usd))
  y <- wbes_to_usd(d, vars = "Sales", deflate = FALSE,
                   fx_extra = data.frame(iso3 = "KEN", year = 2027L, fx = 130))
  expect_equal(y$Sales_usd, 1e8 / 130)
})

test_that("supplementary rates fill every survey's reference fiscal year", {
  need <- data.frame(iso3 = wbes_surveys$iso3, year = wbes_surveys$year - 1L)
  r <- fx_wdi$fx[match(paste(need$iso3, need$year), paste(fx_wdi$iso3, fx_wdi$year))]
  expect_false(anyNA(r))
  get <- function(i, y) fx_wdi$fx[fx_wdi$iso3 == i & fx_wdi$year == y]
  expect_equal(get("TWN", 2023), 31.150)
  expect_equal(get("UZB", 2012), mean(c(1811.86, 1827.89, 1843.5, 1856.15, 1871.44, 1884.75,
                                        1904.9, 1921.74, 1938.6, 1956.21, 1969.43, 1984)),
               tolerance = 1e-6)
  expect_equal(get("UZB", 2013), 2094.988, tolerance = 1e-6)   # WDI, not supplement
  expect_true(all(fx_supplement$quality %in% c("official_national", "international_source",
                                               "calculated_official")))
  expect_equal(fx_wdi$quality[fx_wdi$iso3 == "KEN" & fx_wdi$year == 2017], "wdi")
})

test_that("Somalia 2025 is in US dollars and the Madagascar hypothesis is opt-in", {
  d <- data.frame(iso3 = c("SOM", "MDG"), year = c(2025L, 2022L), Sales = c(110000, 387500))
  u <- wbes_to_usd(d, vars = "Sales", deflate = FALSE)
  expect_equal(u$Sales_usd[1], 110000)
  expect_true(is.na(u$Sales_usd[2]))
  h <- wbes_to_usd(d, vars = "Sales", deflate = FALSE, hypotheses = TRUE)
  mga <- fx_wdi$fx[fx_wdi$iso3 == "MDG" & fx_wdi$year == 2021]
  expect_equal(h$Sales_usd[2], 387500 * 1000 / mga)
  expect_equal(h$Sales_usd[1], 110000)
})

test_that("firm-level fiscal years use a20y where asked, else survey year - 1", {
  d <- data.frame(iso3 = "TWN", year = 2024L, Sales = c(1e8, 1e8, 1e8, 1e8),
                  a20y = c(2023, 2024, 2019, NA))
  u <- wbes_to_usd(d, vars = "Sales", deflate = FALSE, fiscal_year = "firm")
  expect_equal(u$Sales_usd, 1e8 / c(31.150, 32.108, 31.150, 31.150))
  s <- wbes_to_usd(d, vars = "Sales", deflate = FALSE)
  expect_equal(s$Sales_usd, rep(1e8 / 31.150, 4))
  expect_equal(attr(u, "fx_log")$share_own_fy, 0.5)
  ## UZB 2008 did not ask a20y: imputed values are ignored
  z <- data.frame(iso3 = "UZB", year = 2008L, Sales = 1e6, a20y = 2008)
  expect_equal(wbes_to_usd(z, vars = "Sales", deflate = FALSE, fiscal_year = "firm")$Sales_usd,
               1e6 / fx_wdi$fx[fx_wdi$iso3 == "UZB" & fx_wdi$year == 2007])
  expect_error(wbes_to_usd(d[, 1:3], vars = "Sales", fiscal_year = "firm"), "a20y")
})

test_that("sales growth is unit-free, real and annualised", {
  d <- data.frame(iso3 = c("KEN", "MDG", "ZWE"), year = c(2018L, 2022L, 2011L),
                  Sales = c(1331, 1000, 1000), Sales3 = c(1000, 900, 900))
  g <- wbes_sales_growth(d, real = FALSE, type = "rate")
  expect_equal(g[1], 0.1, tolerance = 1e-10)
  expect_false(is.na(g[2]))           # MDG 2022 exclusion is for levels only
  expect_true(is.na(g[3]))            # ZWE 2011 past sales excluded
  gr <- wbes_sales_growth(d[1, ], real = TRUE)
  D <- function(y) fx_wdi$gdp_deflator[fx_wdi$iso3 == "KEN" & fx_wdi$year == y]
  expect_equal(gr, (log(1331 / 1000) - log(D(2017) / D(2014))) / 3)
})

test_that("outcomes, controls and design run on the example data", {
  d <- wbes_outcomes(wbes_example, winsor = c(0.01, 0.99))
  expect_true(all(c("lnSales_usd", "sales_growth", "lnLabProd_usd", "emp_growth",
                    "export_share", "product_innov") %in% names(d)))
  expect_true(all(is.na(d$product_innov[!wbes_asked("h1", d$iso3, d$year)])))
  ## the simulated truth: mean log sales near the generating model
  expect_gt(stats::cor(d$lnSales_usd, log(d$l1), use = "complete.obs"), 0.5)
  d <- wbes_controls(d)
  expect_true(all(c("firm_age", "log_emp", "female_owner", "manager_exp", "sector") %in% names(d)))
  w <- wbes_design(d)
  expect_equal(mean(w$.w), 1)
  s <- as.vector(tapply(w$.w, w$survey, sum))
  expect_equal(s / s[1], rep(1, length(s)))
  expect_equal(attr(w, "design")$n_clusters, 12L)
  expect_error(wbes_design(d, weights = "population"), "raw sampling weight")
})

test_that("so_winsorize caps within groups", {
  x <- c(1:100, 1:100 * 10)
  g <- rep(c("a", "b"), each = 100)
  w <- so_winsorize(x, c(0.05, 0.95), by = g)
  expect_equal(max(w[g == "a"]), stats::quantile(1:100, 0.95, names = FALSE))
  expect_equal(nrow(attr(w, "limits")), 2L)
})

test_that("readers handle csv and rds", {
  f <- tempfile(fileext = ".csv")
  utils::write.csv(wbes_example[1:10, c("CNTname", "year", "Sales")], f)
  d <- wbes_read_standardized(f)
  expect_equal(nrow(d), 10L)
  expect_true(all(c("iso3", "survey", "wb_region") %in% names(d)))
  expect_false(any(names(d) %in% c("", "V1")))
  f2 <- tempfile(fileext = ".rds")
  saveRDS(wbes_example[1:5, c("CNTname", "year")], f2)
  expect_equal(nrow(wbes_read_gem(f2)), 5L)
  expect_error(wbes_read_standardized(tempfile(fileext = ".csv")), "not found")
})

test_that("Stata files are read as plain columns", {
  skip_if_not_installed("haven")
  x <- wbes_example[1:6, c("CNTname", "year", "Sales")]
  f <- tempfile(fileext = ".dta"); haven::write_dta(x, f)
  d <- wbes_read_standardized(f)
  expect_equal(nrow(d), 6L)
  expect_equal(d$Sales, x$Sales, ignore_attr = TRUE)
  ## no value labels and, with haven >= 2.6.0, no "haven_meta" objects
  expect_false(any(vapply(d, function(z) !is.null(attr(z, "haven_meta")) || inherits(z, "haven_labelled"), TRUE)))
})

test_that("wbes_join_raw joins and recodes raw items", {
  raw <- data.frame(idstd = wbes_example$idstd[1:4], k8 = c(1, 2, -9, 1), wt = c(10, 20, 5, 8),
                    Sales = 1)
  raw0 <- raw; raw0$k8[4] <- 0                       # stray code seen in raw k8
  j0 <- wbes_join_raw(wbes_example[1:4, c("idstd", "year")], raw0, items = "k8")
  expect_equal(j0$k8, c(1, 0, NA, NA))
  ex <- wbes_example[1:5, setdiff(names(wbes_example), "k8")]
  j <- wbes_join_raw(ex, raw, items = c("k8", "wt", "Sales"))
  expect_equal(j$k8, c(1, 0, NA, 1, NA))
  expect_equal(j$k8_code, c(1, 2, -9, 1, NA))
  expect_equal(j$wt, c(10, 20, 5, 8, NA))
  expect_true("Sales_raw" %in% names(j))
  expect_equal(attr(j, "join_report")$matched, 4L)
  expect_error(wbes_join_raw(wbes_example[1:2, ], raw, items = "zz"), "not in `raw`")
})

test_that("the ComprehData5 credit column is documented as k82", {
  expect_equal(wbes_derived$items[wbes_derived$name == "LineCredORLoanFinInst"], "k82")
  expect_equal(wbes_derived$cd5_fill[wbes_derived$name == "CapcityUtilzation"], "0 (zero-filled)")
})

test_that("wbes_mask_imputed restores missing values from the raw file", {
  ex <- wbes_example[1:5, ]
  raw <- data.frame(idstd = ex$idstd, d2 = c(5e6, -9, NA, 2e6, 1e6), n3 = c(1, 1, 1, -8, 1),
                    b4 = c(1, 2, NA, 1, -9))
  m <- wbes_mask_imputed(ex, raw, vars = c("Sales", "Sales3", "femOwner"), verbose = FALSE)
  expect_equal(is.na(m$Sales), c(FALSE, TRUE, TRUE, FALSE, FALSE))
  expect_equal(is.na(m$Sales3), c(FALSE, FALSE, FALSE, TRUE, FALSE))
  expect_equal(is.na(m$femOwner), c(FALSE, FALSE, TRUE, FALSE, TRUE))
  expect_equal(attr(m, "imputed_report")$n_masked, c(2L, 1L, 2L))
  expect_error(wbes_mask_imputed(ex, raw, vars = "iCert"), "not in `raw`")
  expect_warning(wbes_mask_imputed(ex, raw[1:4, ], vars = "Sales", verbose = FALSE), "not in `raw`")
})
