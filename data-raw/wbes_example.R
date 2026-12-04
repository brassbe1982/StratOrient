## ============================================================================
## data-raw/wbes_example.R
## Simulated firm-level data in the layout of the treated WBES Standardized
## Dataset (ComprehData5). NO REAL FIRM DATA: every value is drawn from the
## distributions below. Survey identifiers (economy, year) are real WBES surveys
## so that item availability, exchange rates and deflators apply. As in
## ComprehData5, items not asked in a survey are filled with 0 ("No"), which is
## what wbes_mask_not_asked() is designed to undo.
## Run from the package root after wbes_metadata.R and fx_wdi.R.
## ============================================================================

for (f in c("wbes_surveys", "wbes_availability", "wbes_countries", "fx_wdi"))
  load(file.path("data", paste0(f, ".rda")))
set.seed(20261129)

pick <- data.frame(iso3 = c("KEN", "KEN", "IND", "IND", "BRA", "TUR", "TUR", "EGY",
                            "VNM", "POL", "GHA", "COL"),
                   year = c(2013, 2018, 2014, 2022, 2009, 2019, 2024, 2020,
                            2015, 2019, 2023, 2023))
key <- paste(pick$iso3, pick$year)
stopifnot(all(key %in% paste(wbes_surveys$iso3, wbes_surveys$year)))
fxk <- fx_wdi[!is.na(fx_wdi$fx), ]
rate <- function(i, y) fxk$fx[match(paste(i, y), paste(fxk$iso3, fxk$year))]
defl <- function(i, y) fx_wdi$gdp_deflator[match(paste(i, y), paste(fx_wdi$iso3, fx_wdi$year))]
stopifnot(!anyNA(rate(pick$iso3, pick$year - 1)), !anyNA(defl(pick$iso3, pick$year - 4)))
asked <- function(item, i, y) {
  a <- wbes_availability[wbes_availability$item == item, ]
  s <- a$share_asked[match(paste(i, y), paste(a$iso3, a$year))]
  !is.na(s) & s >= 0.5
}

n_per <- 200L
d <- pick[rep(seq_len(nrow(pick)), each = n_per), ]
n <- nrow(d)
d$CNTname <- wbes_countries$raw_name[match(d$iso3, wbes_countries$iso3)]
d$idstd <- 900000L + seq_len(n)
cty <- as.numeric(factor(d$iso3))
ce <- stats::rnorm(length(unique(d$iso3)), 0, 0.5)[cty]          # economy effect

## firm characteristics
d$size <- sample(1:3, n, replace = TRUE, prob = c(0.45, 0.35, 0.20))
d$l1 <- round(exp(stats::rnorm(n, c(1.8, 3.2, 5.0)[d$size], 0.4)))
d$l2 <- pmax(1, round(d$l1 * exp(stats::rnorm(n, -0.05, 0.25))))
d$nyearsOper <- pmax(1, round(stats::rgamma(n, 2.2, 0.12)))
d$MangYrExpSect <- pmax(1, round(stats::rgamma(n, 3, 0.18)))
d$femOwner <- stats::rbinom(n, 1, 0.3)
d$sector_MS <- sample(c("Manufacturing", "Retail", "Other Services"), n, replace = TRUE,
                      prob = c(0.45, 0.25, 0.30))
d$strata <- paste(d$iso3, d$sector_MS, d$size, sep = "_")
lat <- 0.5 * scale(log(d$l1))[, 1] + 0.2 * scale(log(d$nyearsOper))[, 1] + ce +
  stats::rnorm(n, 0, 0.7)                                           # latent capability
p <- function(a) stats::plogis(a + 0.9 * lat)

## strategy items (0/1)
d$ChecAndORSavAccOwnshp <- stats::rbinom(n, 1, p(2.0))
d$OverDraftFacility <- stats::rbinom(n, 1, p(-0.6))
d$k8 <- ifelse(stats::rbinom(n, 1, p(-0.9)) == 1, 1L, 2L)       # raw coding 1 = yes, 2 = no
d$iCert <- stats::rbinom(n, 1, p(-1.4))
d$web <- stats::rbinom(n, 1, p(0.2))
d$RnDSpendgly <- stats::rbinom(n, 1, p(-1.8))
d$ForgLicenTechUse <- stats::rbinom(n, 1, p(-2.0))
d$formTraining <- stats::rbinom(n, 1, p(-0.7))
d$extAudit <- stats::rbinom(n, 1, p(0.1))
d$PerfIndMonitorg <- stats::rbinom(n, 1, p(-1.0))
d$xtionProvisTarg <- stats::rbinom(n, 1, p(-1.0))
d$PerfBonusTarg <- stats::rbinom(n, 1, p(-1.6))
d$C02Monitoring <- stats::rbinom(n, 1, p(-2.5))
d$EnergMgtMeas3y <- stats::rbinom(n, 1, p(-1.6))
d$OutputInnov3y <- stats::rbinom(n, 1, p(-1.0 + 0.6 * d$RnDSpendgly))
d$ProcessInnov3y <- stats::rbinom(n, 1, p(-1.2 + 0.5 * d$RnDSpendgly))

## outcomes: log sales in constant 2015 USD with known configuration effects
fin <- d$ChecAndORSavAccOwnshp + d$OverDraftFacility + (d$k8 == 1)
ln_usd <- 11.5 + 0.9 * log(d$l1) + 0.10 * fin + 0.08 * d$iCert * d$web + 0.6 * lat +
  stats::rnorm(n, 0, 0.6)
g_real <- 0.02 + 0.015 * d$OverDraftFacility + 0.1 * lat / 3 + stats::rnorm(n, 0, 0.12)
fy <- d$year - 1L
load(file.path("data", "us_deflator.rda"))
usd_def <- us_deflator$deflator[match(fy, us_deflator$year)] /
  us_deflator$deflator[us_deflator$year == 2015]
d$Sales <- round(exp(ln_usd) * usd_def * rate(d$iso3, fy), -2)
## sales 3 years ago in local currency: real growth plus local inflation
infl <- defl(d$iso3, fy) / defl(d$iso3, fy - 3L)
d$Sales3 <- round(d$Sales / (exp(3 * g_real) * infl), -2)
d$d3c <- ifelse(stats::rbinom(n, 1, p(-1.5)) == 1, round(stats::runif(n, 10, 90)), 0)
d$CapcityUtilzation <- ifelse(d$sector_MS == "Manufacturing",
                              round(pmin(100, stats::rnorm(n, 72, 15))), NA)

## ComprehData5 behaviour: items not asked in a survey are filled with 0 ("No")
fill <- c(PerfIndMonitorg = "r2", xtionProvisTarg = "r4", PerfBonusTarg = "r8",
          C02Monitoring = "ge7", EnergMgtMeas3y = "ge8d", OutputInnov3y = "h1",
          ProcessInnov3y = "h5", RnDSpendgly = "h8", ForgLicenTechUse = "e6",
          OverDraftFacility = "k7")
for (v in names(fill)) d[[v]][!asked(fill[[v]], d$iso3, d$year)] <- 0L

## survey weights: wt_rs sums to 1 within each survey, as in ComprehData5
raw_w <- stats::rgamma(n, 2, 2) * c(3, 1.5, 0.6)[d$size]
d$wt_rs <- raw_w / stats::ave(raw_w, paste(d$iso3, d$year), FUN = sum)

d$survey <- paste(d$iso3, d$year, sep = "_")
d$wb_region <- wbes_countries$wb_region[match(d$iso3, wbes_countries$iso3)]
wbes_example <- d[, c("idstd", "CNTname", "iso3", "year", "survey", "wb_region", "strata",
                      "sector_MS", "size", "wt_rs", "Sales", "Sales3", "l1", "l2", "d3c",
                      "CapcityUtilzation", "nyearsOper", "MangYrExpSect", "femOwner",
                      "ChecAndORSavAccOwnshp", "OverDraftFacility", "k8", "iCert", "web",
                      "RnDSpendgly", "ForgLicenTechUse", "formTraining", "extAudit",
                      "PerfIndMonitorg", "xtionProvisTarg", "PerfBonusTarg",
                      "C02Monitoring", "EnergMgtMeas3y", "OutputInnov3y", "ProcessInnov3y")]
wbes_example$year <- as.integer(wbes_example$year)
rownames(wbes_example) <- NULL
attr(wbes_example, "truth") <- list(
  lnSales_usd = "11.5 + 0.9 log(l1) + 0.10 (account + overdraft + loan) + 0.08 iCert x web + 0.6 latent + N(0, 0.6^2)",
  sales_growth = "real annual log growth 0.02 + 0.015 overdraft + 0.033 latent + N(0, 0.12^2)",
  note = "latent capability raises both adoption and outcomes (confounding)")
save(wbes_example, file = "data/wbes_example.rda", compress = "xz")
message("wbes_example: ", nrow(wbes_example), " simulated firms in ", nrow(pick), " surveys")
