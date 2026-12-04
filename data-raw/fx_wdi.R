## ============================================================================
## data-raw/fx_wdi.R
## Builds the currency tables shipped with StratOrient:
##   fx_wdi         official exchange rate (LCU per USD, period average,
##                  WDI PA.NUS.FCRF) and PPP conversion factor (PA.NUS.PPP)
##                  for every WBES economy, 2004-2025
##   us_deflator    US GDP deflator (NY.GDP.DEFL.ZS), for constant-USD values
##   fx_gem_legacy  the exchange-rate table used by the eight 2019-2020
##                  ECA-MENA strategy-index studies (identical in all eight)
## Run from the package root after data-raw/wbes_metadata.R. Requires internet.
## The raw download is archived for provenance because WDI revises its series.
## ============================================================================

load("data/wbes_surveys.rda")
iso <- sort(unique(wbes_surveys$iso3))
api_iso <- ifelse(iso == "XKX", "XK", iso)     # WDI API code for Kosovo

## Vintage: reuse the archived download unless STRATORIENT_WDI_REFRESH=true, so that
## rebuilding the package does not silently change the WDI vintage.
arch_dir <- file.path("..", "..", "05_Data-and-results", "metadata")
archived <- sort(list.files(arch_dir, pattern = "^wdi_raw_.*\\.csv$", full.names = TRUE))
if (length(archived) && !identical(Sys.getenv("STRATORIENT_WDI_REFRESH"), "true")) {
  arch <- utils::tail(archived, 1)
  w <- utils::read.csv(arch, stringsAsFactors = FALSE)
  dl_date <- sub("^wdi_raw_(.*)\\.csv$", "\\1", basename(arch))
  message("using archived WDI download: ", arch)
} else {
  ind <- c(fx = "PA.NUS.FCRF", ppp = "PA.NUS.PPP", gdpdefl = "NY.GDP.DEFL.ZS")
  w <- WDI::WDI(country = c(api_iso, "US"), indicator = ind, start = 2004, end = 2025,
                extra = FALSE)
  w$iso3c <- countrycode::countrycode(w$iso2c, "iso2c", "iso3c",
                                      custom_match = c(XK = "XKX"))
  dl_date <- format(Sys.Date())
  arch <- file.path(arch_dir, paste0("wdi_raw_", dl_date, ".csv"))
  utils::write.csv(w, arch, row.names = FALSE)
  message("archived raw WDI download: ", arch)
}

## Keep the local GDP deflator (NY.GDP.DEFL.ZS) for real growth in local currency
defl <- w[w$iso3c %in% iso, c("iso3c", "year", "gdpdefl")]
names(defl) <- c("iso3", "year", "gdp_deflator")
fx_wdi <- w[w$iso3c %in% iso, c("iso3c", "year", "fx", "ppp")]
names(fx_wdi)[1] <- "iso3"
fx_wdi$source <- "WDI"

## Documented overrides (each one is listed in ?fx_wdi):
##  PSE: no WDI rate; WBES West Bank and Gaza monetary values are treated as USD
##       (as in the legacy studies).
##  LBN: WDI official rate = the 1507.5 peg for the survey years used.
##  ZWE: multi-currency (US dollar) regime from February 2009 to February 2019;
##       WDI has no official rate for these years, values are treated as USD.
##  TKM: manat pegged at 3.50 per USD since January 2015 (WDI gap for 2023).
##  Supplement (data-raw/fx_supplement.R, run first): TWN 2023-2024 (not in WDI),
##  UZB 2007, 2008, 2012, and 2024 rates not yet published by WDI (AFG, GIN, MRT,
##  MWI, SOM). Added only where WDI has no rate; source and quality are kept.
pse <- data.frame(iso3 = "PSE", year = 2004:2025, fx = 1, ppp = NA_real_,
                  source = "override: values treated as USD")
zwe <- data.frame(iso3 = "ZWE", year = 2009:2018, fx = 1, ppp = NA_real_,
                  source = "override: dollarised economy (multi-currency regime 2009-2019)")
tkm <- data.frame(iso3 = "TKM", year = 2015:2025, fx = 3.5, ppp = NA_real_,
                  source = "override: official peg 3.50 TMT per USD since 2015")
keep_wdi <- function(d, ovr) !(paste(d$iso3, d$year) %in% paste(ovr$iso3, ovr$year)) |
  !is.na(d$fx)
fx_wdi <- fx_wdi[keep_wdi(fx_wdi, pse) & keep_wdi(fx_wdi, zwe) & keep_wdi(fx_wdi, tkm), ]
## an override is added only where WDI has no rate
add_missing <- function(d, ovr) rbind(d, ovr[!(paste(ovr$iso3, ovr$year) %in%
                                                  paste(d$iso3, d$year)[!is.na(d$fx)]), ])
fx_wdi <- add_missing(add_missing(add_missing(fx_wdi[!is.na(fx_wdi$fx), ], pse), zwe), tkm)
load("data/fx_supplement.rda")
sup <- data.frame(iso3 = fx_supplement$iso3, year = fx_supplement$year, fx = fx_supplement$fx,
                  ppp = NA_real_, source = paste0("supplement: ", fx_supplement$source))
fx_wdi <- add_missing(fx_wdi, sup)
fx_wdi <- fx_wdi[!duplicated(fx_wdi[, c("iso3", "year")], fromLast = TRUE), ]
fx_wdi <- merge(fx_wdi, defl, by = c("iso3", "year"), all = TRUE)
fx_wdi$source[is.na(fx_wdi$source)] <- "WDI (deflator only)"
fx_wdi$quality <- ifelse(grepl("^WDI", fx_wdi$source), "wdi",
                  ifelse(grepl("^override", fx_wdi$source), "override",
                         fx_supplement$quality[match(paste(fx_wdi$iso3, fx_wdi$year),
                                                     paste(fx_supplement$iso3, fx_supplement$year))]))
fx_wdi <- fx_wdi[order(fx_wdi$iso3, fx_wdi$year),
                 c("iso3", "year", "fx", "ppp", "gdp_deflator", "source", "quality")]
rownames(fx_wdi) <- NULL
attr(fx_wdi, "downloaded") <- dl_date

us <- w[w$iso3c == "USA", c("year", "gdpdefl")]
us <- us[order(us$year), ]
us_deflator <- data.frame(year = us$year, deflator = us$gdpdefl)
attr(us_deflator, "downloaded") <- dl_date

## Legacy table of the eight ECA-MENA studies (byte-identical copies)
legacy <- file.path("..", "..", "Initial document files", "Before_upgraded-Full_Length",
                    "R_Replication_FIVI", "supplementary materials", "R", "fx_wdi.csv")
fx_gem_legacy <- utils::read.csv(legacy, stringsAsFactors = FALSE, na.strings = "")
fx_gem_legacy$note[is.na(fx_gem_legacy$note)] <- ""

## Report coverage: survey years (fiscal year = survey year - 1) without a rate
need <- data.frame(iso3 = wbes_surveys$iso3, year = wbes_surveys$year - 1L)
m <- merge(need, fx_wdi, all.x = TRUE)
miss <- unique(m[is.na(m$fx), c("iso3", "year")])
message("survey fiscal years without an exchange rate: ", nrow(miss))
if (nrow(miss)) print(miss)

save(fx_wdi, file = "data/fx_wdi.rda", compress = "xz")
save(us_deflator, file = "data/us_deflator.rda", compress = "xz")
save(fx_gem_legacy, file = "data/fx_gem_legacy.rda", compress = "xz")
