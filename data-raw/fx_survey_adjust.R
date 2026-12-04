## ============================================================================
## data-raw/fx_survey_adjust.R
## Survey-level corrections to the currency of WBES monetary items, established
## by the WP-1 audit (05_Data-and-results/scripts/fx_audit.R, 29 Nov 2026):
##   * median USD sales by survey vs the economy's other surveys and the region;
##   * sales and labour cost per employee (unit-sensitive);
##   * median ratio of sales 3 years ago (n3) to current sales (d2);
##   * continuity of WDI rates across each known redenomination (WDI back-converts
##     the history of BLR, GHA, ZMB, SLE, MRT and VEN to the new currency, but
##     keeps national currencies before euro adoption).
## Actions:
##   divide  reported value / factor gives the currency WDI uses (redenomination)
##   usd     values were recorded in US dollars (rate 1)
##   exclude unit cannot be established; the item is set to NA for this survey
## `items`: "monetary" (d2, n3, n2a, n2a2, n2b, n2k, n2l, n5a, n5b and the derived
## Sales, Sales3, laborCost, ... columns) or a single raw item such as "n3".
## ============================================================================

a <- function(iso3, year, items, action, factor, reason, evidence, confidence)
  data.frame(iso3 = iso3, year = as.integer(year), items = items, action = action,
             factor = factor, reason = reason, evidence = evidence,
             confidence = confidence, stringsAsFactors = FALSE)

fx_survey_adjust <- rbind(
  a("BLR", 2008, "monetary", "divide", 1e4, "BYR to BYN redenomination (July 2016, 10,000:1)",
    "WDI rates continuous across 2016 (back-converted); median USD sales 3.6 log10 above region; /1e4 matches BLR 2018", "high"),
  a("BLR", 2013, "monetary", "divide", 1e4, "BYR to BYN redenomination (July 2016, 10,000:1)",
    "as BLR 2008; median USD sales 3.2 log10 above region", "high"),
  a("GHA", 2007, "monetary", "divide", 1e4, "old to new cedi (July 2007, 10,000:1); fiscal year 2006",
    "WDI continuous across 2007; median USD sales 3.3 log10 above the economy's other surveys", "high"),
  a("ZMB", 2007, "monetary", "divide", 1e3, "kwacha rebasing (January 2013, 1,000:1)",
    "WDI continuous across 2013; median USD sales 2.8 log10 above other ZMB surveys", "high"),
  a("ZMB", 2013, "monetary", "divide", 1e3, "kwacha rebasing (January 2013, 1,000:1); fiscal year 2012",
    "as ZMB 2007; 2.2 log10 above other ZMB surveys", "high"),
  a("SLE", 2009, "monetary", "divide", 1e3, "SLL to SLE redenomination (July 2022, 1,000:1)",
    "WDI back-converted (2021 rate 10.4 SLE per USD); /1e3 aligns with SLE 2023 and the region", "high"),
  a("SLE", 2017, "monetary", "divide", 1e3, "SLL to SLE redenomination (July 2022, 1,000:1)",
    "as SLE 2009", "high"),
  a("MRT", 2006, "monetary", "divide", 10, "MRO to MRU redenomination (January 2018, 10:1)",
    "WDI continuous across 2018 (ratio 1.00); median USD sales 0.85 log10 above region", "medium"),
  a("MRT", 2014, "monetary", "divide", 10, "MRO to MRU redenomination (January 2018, 10:1)",
    "as MRT 2006; median USD sales 1.28 log10 above region", "medium"),
  a("VEN", 2006, "monetary", "divide", 1e3, "VEB to VEF redenomination (January 2008, 1,000:1); fiscal year 2005",
    "WDI continuous across 2008; median USD sales 2.4 log10 above region", "high"),
  a("LBR", 2017, "monetary", "usd", NA_real_, "values recorded in US dollars (dual-currency economy)",
    "in LRD, sales per employee would be USD 47 and labour cost per employee USD 5; in USD they are 4,444 and 429", "high"),
  a("LBR", 2025, "monetary", "usd", NA_real_, "values recorded in US dollars (dual-currency economy)",
    "in LRD, sales per employee would be USD 18; in USD 3,455", "high"),
  a("ZWE", 2025, "monetary", "usd", NA_real_, "values recorded in US dollars",
    "sales (22.6k) and labour cost (7.0k) per employee continue the USD-recorded ZWE 2011/2016 series; at the WDI rate they would be USD 7 and 2", "medium"),
  a("KHM", 2013, "monetary", "exclude", NA_real_, "mixed units within the survey",
    "d2 appears to be in USD (sales per employee 2,356) while n3/d2 has median 139 and labour cost per employee is implausible in either unit", "high"),
  a("SOM", 2025, "monetary", "usd", NA_real_, "values recorded in US dollars (dollarised economy; no domestic currency issued since 1991)",
    "at 28,118 SOS per USD, sales per employee would be USD 0.33 and labour cost per employee USD 0.09; in USD they are 9,286 and 2,400 (PI review flagged the risk; confirmed in the data)", "high"),
  a("MDG", 2022, "monetary", "exclude", NA_real_,
    "scale unconfirmed: leading hypothesis thousands of ariary (multiply by 1,000)",
    paste("World Bank microdata metadata: monetary variables in Malagasy ariary, so not USD (PI review);",
          "in plain MGA, sales per employee would be USD 6, below monthly pay in the World Bank 2025",
          "Madagascar Economic Update (compensation reported in thousand MGA);",
          "the thousand-MGA reading matches the 2009 survey (sales per employee USD 6,267 vs 5,620).",
          "No World Bank statement confirms the multiplier; awaiting the Enterprise Analysis Unit.",
          "Excluded from levels; growth (unit-free) retained."), "pending confirmation"),
  a("ZWE", 2011, "n3", "exclude", NA_real_, "sales 3 years ago fall in the 2008 hyperinflation (ZWD)",
    "median n3/d2 = 7.5", "high"),
  a("AGO", 2010, "n3", "exclude", NA_real_, "unit of sales 3 years ago inconsistent with current sales",
    "median n3/d2 = 0.029", "high")
)
## For MDG 2022 the exclusion applies to levels only; growth uses d2 and n3 together
## and is unit-free. wbes_sales_growth() honours this through `levels_only`.
fx_survey_adjust$levels_only <- fx_survey_adjust$iso3 == "MDG" & fx_survey_adjust$year == 2022L
## Leading hypothesis, for sensitivity analysis only (see ?fx_survey_adjust):
## divide by 0.001, i.e. multiply the reported value by 1,000.
fx_survey_adjust$hypothesis_action <- ifelse(fx_survey_adjust$levels_only, "divide", NA_character_)
fx_survey_adjust$hypothesis_factor <- ifelse(fx_survey_adjust$levels_only, 0.001, NA_real_)

save(fx_survey_adjust, file = "data/fx_survey_adjust.rda", compress = "xz")
message("fx_survey_adjust: ", nrow(fx_survey_adjust), " survey corrections")
