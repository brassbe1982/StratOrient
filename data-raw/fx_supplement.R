## ============================================================================
## data-raw/fx_supplement.R
## Exchange rates that complete WDI PA.NUS.FCRF for WBES surveys (29 Nov 2026).
## Sources were proposed in the PI's review of the eight missing survey rates and
## checked against the data in WP-1:
##  * The needed year is the firm's last completed fiscal year. For Uzbekistan
##    2008/2013 (no a20y item) that is 2007/2012; WDI already has 2013, so the
##    review's "WDI 2013" correction did not fill the gap, and 2007 and 2012 were
##    added from IMF-consistent sources.
##  * Taiwan 2024: 503 of 612 firms closed their fiscal year in 2023, 109 in 2024,
##    so both years are included.
##  * Somalia 2025 is recorded in US dollars (see fx_survey_adjust); its rate is
##    kept for reference only.
## All rates are local currency units per US dollar, period averages.
## ============================================================================

s <- function(iso3, year, fx, currency, source, basis, quality, note = "")
  data.frame(iso3 = iso3, year = as.integer(year), fx = fx, currency = currency,
             source = source, basis = basis, quality = quality, note = note,
             stringsAsFactors = FALSE)

fx_supplement <- rbind(
  s("TWN", 2023, 31.150, "TWD", "Central Bank of the Republic of China (Taiwan), Annual Report 2023",
    "interbank closing rates, annual average", "official_national",
    "fiscal year of 503 of 612 firms in the 2024 survey"),
  s("TWN", 2024, 32.108, "TWD", "Central Bank of the Republic of China (Taiwan), exchange-rate table",
    "interbank closing rates, annual average", "official_national",
    "fiscal year of 109 of 612 firms in the 2024 survey (firm-level fiscal year option)"),
  s("UZB", 2007, 1260.83333, "UZS", "Penn World Table 7.1, XRAT (from IMF IFS); FRED FXRATEUZA618NUPN",
    "annual average", "international_source",
    "fiscal year of the 2008 survey; Central Bank of Uzbekistan weekly rates ran 1,240-1,289 in 2007"),
  s("UZB", 2008, 1314.16667, "UZS", "Penn World Table 7.1, XRAT (from IMF IFS); FRED FXRATEUZA618NUPN",
    "annual average", "international_source",
    "not needed by default (the 2008 survey refers to fiscal 2007); the PI review's mean of 54 weekly CBU quotations is 1,321.14"),
  s("UZB", 2012, 1897.53917, "UZS", "BIS WS_XRU, series M.UZ.UZS.A (monthly averages)",
    "mean of the 12 monthly period averages, Jan-Dec 2012 (1,811.86 to 1,984.00)",
    "calculated_official", "fiscal year of the 2013 survey; IMF CR 13/278 gives only end-of-period rates (2011: 1,795; 2012: 1,986)"),
  s("AFG", 2024, 70.032, "AFN", "UNCTAD 2024 country profile (PI review)", "annual average",
    "international_source", "UN Statistics Division: 70.04"),
  s("GIN", 2024, 8613.5, "GNF", "UNCTAD 2024 country profile (PI review)", "annual average",
    "international_source", "year-end rate about 8,638 not used"),
  s("MRT", 2024, 39.660, "MRU", "UNCTAD 2024 country profile (PI review)", "annual average",
    "international_source", "new ouguiya (MRU)"),
  s("MWI", 2024, 1738.34, "MWK", "Reserve Bank of Malawi TT middle rate, annual average, via CDH Investment Bank Annual Economic Review 2024 (PI review)",
    "annual average of TT middle rate", "official_national",
    "UNCTAD gives 1,734.278; year-end 1,749.93 and cash-bureau 1,934.26 not used; 144 of 153 firms closed fiscal 2025 (no rate yet)"),
  s("SOM", 2024, 28117.83, "SOS", "Central Bank of Somalia annual mid-rate, via Somali National Bureau of Statistics (PI review)",
    "annual mid-rate", "official_national",
    "reference only: the 2025 survey is recorded in US dollars (fx_survey_adjust)")
)
save(fx_supplement, file = "data/fx_supplement.rda", compress = "xz")
message("fx_supplement: ", nrow(fx_supplement), " rates")
