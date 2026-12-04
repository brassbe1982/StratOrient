#' WBES Standardized Dataset items
#'
#' One row per item of the World Bank Enterprise Surveys Standardized Dataset
#' (version of 28 July 2026), with the label from the survey file. Metadata only;
#' no firm data.
#'
#' @format A data frame with columns:
#' \describe{
#'   \item{item}{Raw item code, for example `"k6"`.}
#'   \item{label}{Question label.}
#'   \item{module}{Questionnaire module (from the code prefix).}
#'   \item{type}{`binary_1yes_2no`, `binary_01`, `categorical`, `numeric`, `text` or `empty`.}
#'   \item{share_asked_all}{Share of all firms with a non-missing answer.}
#' }
#' @source World Bank Enterprise Surveys, <https://www.enterprisesurveys.org/en/enterprisesurveys>;
#'   built by `data-raw/wbes_metadata.R`.
"wbes_items"

#' Derived variables of the treated Standardized Dataset (ComprehData5)
#'
#' The derived columns created by the data-treatment script `WBESData_Script2.R`
#' and the raw items each one uses. [wbes_mask_not_asked()] uses it to mask a
#' derived column whenever one of its source items was not asked.
#'
#' @format A data frame with columns `name` (derived column), `items` (raw items,
#'   separated by `+`) and `rule` (how it is computed).
#' @source `WBESData_Script2.R` (28 July 2026 treatment).
"wbes_derived"

#' WBES surveys in the Standardized Dataset
#'
#' One row per survey (economy and year): 471 surveys of 181 economies,
#' 2006-2026.
#'
#' @format A data frame with columns `iso3`, `country`, `year`, `wb_region` (WBES
#'   region: AFR, EAP, ECA, LAC, MNA, SAR; `"NA"` = North America), `region_raw`
#'   (region label in the file), `n_firms` and `raw_names` (spelling of the
#'   economy in the file).
#' @source World Bank Enterprise Surveys; built by `data-raw/wbes_metadata.R`.
"wbes_surveys"

#' WBES country names and ISO3 codes
#'
#' Maps every economy name used in the Standardized Dataset to an ISO3 code. Five
#' economies appear under two spellings (for example `"Saudi Arabia"` and
#' `"SaudiArabia"`).
#'
#' @format A data frame with columns `raw_name`, `iso3`, `country` (standard
#'   English name) and `wb_region`.
#' @source Built by `data-raw/wbes_metadata.R` with 'countrycode'.
"wbes_countries"

#' Item availability by WBES survey
#'
#' For each survey (economy and year) and item, the share of firms with a
#' non-missing answer in the raw (pre-imputation) Standardized Dataset. In the
#' raw files an item that was not asked is system missing, so a share near 0
#' means "not asked". Pairs with share 0 are omitted.
#'
#' @format A data frame with columns `iso3`, `year`, `item`, `share_asked`.
#' @source Built by `data-raw/wbes_metadata.R` from the raw Standardized Dataset
#'   (`df.rda`, 292,314 firms). Aggregate metadata; no firm data.
"wbes_availability"

#' Exchange rates, PPP factors and GDP deflators for WBES economies
#'
#' Official exchange rate (local currency per US dollar, period average; WDI
#' `PA.NUS.FCRF`), PPP conversion factor (`PA.NUS.PPP`) and GDP deflator
#' (`NY.GDP.DEFL.ZS`) for the 181 WBES economies, 2004-2025, downloaded from the
#' World Development Indicators on 29 November 2026.
#'
#' @format A data frame with columns `iso3`, `year`, `fx`, `ppp`,
#'   `gdp_deflator`, `source` and `quality` (`wdi`, `override`, or the quality
#'   class of a supplementary rate).
#' @details Documented overrides (`source` starts with "override"):
#'   * West Bank and Gaza: no WDI rate; values are treated as US dollars (as in
#'     the 2019-2020 ECA-MENA studies);
#'   * Zimbabwe 2009-2018: multi-currency (US dollar) regime, rate 1;
#'   * Turkmenistan from 2015: official peg of 3.50 manat per US dollar.
#'
#'   Rates WDI does not provide are completed from [fx_supplement] (`source`
#'   starts with "supplement"): Taiwan 2023-2024, Uzbekistan 2007, 2008 and
#'   2012, and 2024 for Afghanistan, Guinea, Mauritania, Malawi and Somalia.
#'   WDI back-converts the history of some redenominated currencies; the affected
#'   surveys are corrected through [fx_survey_adjust].
#' @source World Bank, World Development Indicators, through 'WDI'; built by
#'   `data-raw/fx_wdi.R` (the raw download is archived with the project).
"fx_wdi"

#' Supplementary exchange rates
#'
#' Rates (local currency per US dollar, period averages) for WBES survey fiscal
#' years that WDI `PA.NUS.FCRF` does not cover, with their source, basis and
#' quality class. They are merged into [fx_wdi] only where WDI has no rate.
#'
#' @format A data frame with columns `iso3`, `year` (the rate's calendar year),
#'   `fx`, `currency`, `source`, `basis`, `quality` (`official_national`,
#'   `international_source` or `calculated_official`) and `note`.
#' @details
#' * Taiwan 2023 (31.150) and 2024 (32.108): Central Bank of the Republic of China
#'   (Taiwan). Most firms in the 2024 survey closed their fiscal year in 2023.
#' * Uzbekistan 2007 and 2008: Penn World Table 7.1 (from IMF International
#'   Financial Statistics). Uzbekistan 2012: mean of the twelve BIS monthly
#'   averages. The 2008 and 2013 surveys refer to fiscal 2007 and 2012; WDI has
#'   2013 onwards.
#' * 2024 for Afghanistan, Guinea, Mauritania (UNCTAD country profiles), Malawi
#'   (Reserve Bank of Malawi TT middle rate) and Somalia (Central Bank of Somalia
#'   mid-rate). The Somalia 2025 survey is recorded in US dollars, so its rate is
#'   kept for reference only.
#' @source `data-raw/fx_supplement.R`; sources in the `source` column.
"fx_supplement"

#' US GDP deflator
#'
#' Used by [wbes_to_usd()] to express US dollar values in constant dollars.
#'
#' @format A data frame with columns `year` and `deflator` (WDI `NY.GDP.DEFL.ZS`,
#'   United States).
#' @source World Bank, World Development Indicators.
"us_deflator"

#' Exchange rates of the 2019-2020 ECA-MENA strategy-index studies
#'
#' The table used by the eight ECA-MENA strategy-index studies on the
#' 2019-2020 ECA-MENA surveys (EVMSSI, ISVI, FIVI, EMSI, UMSI, CO2MSI, GSVI,
#' SGPII). It is identical in all eight replication packages and equal to
#' [fx_wdi] for those years; it is kept so that replications use exactly the
#' original inputs.
#'
#' @format A data frame with columns `CNTname`, `iso3`, `fx_2017`, `fx_2018`,
#'   `fx_2019` (local currency per US dollar) and `note`.
#' @source WDI `PA.NUS.FCRF`; Lebanon at the official peg of 1507.5; West Bank and
#'   Gaza treated as US dollars.
"fx_gem_legacy"

#' Survey-level currency corrections
#'
#' Corrections found by auditing WBES sales against exchange rates (median US
#' dollar sales by survey, sales and labour cost per employee, and the ratio of
#' past to current sales):
#' * redenominations whose history WDI back-converts (Belarus 2008 and 2013,
#'   Ghana 2007, Zambia 2007 and 2013, Sierra Leone 2009 and 2017, Mauritania
#'   2006 and 2014, Venezuela 2006): values are divided by the redenomination
#'   factor;
#' * surveys recorded in US dollars (Liberia 2017 and 2025, Zimbabwe 2025,
#'   Somalia 2025);
#' * units that cannot be established (Cambodia 2013, mixed units; Madagascar
#'   2022, levels only), and past sales that are inconsistent with current sales
#'   (Zimbabwe 2011, Angola 2010): set to `NA`.
#'
#' For Madagascar 2022 the World Bank metadata give the currency as Malagasy
#' ariary; the leading hypothesis is that values are in thousands of ariary. It is
#' recorded in `hypothesis_action`/`hypothesis_factor` and applied only with
#' `wbes_to_usd(..., hypotheses = TRUE)`, for sensitivity analysis.
#'
#' @format A data frame with columns `iso3`, `year` (survey year), `items`
#'   (`"monetary"` or a single item), `action` (`divide`, `usd`, `exclude`),
#'   `factor`, `reason`, `evidence`, `confidence`, `levels_only` (the
#'   exclusion does not apply to unit-free growth rates), `hypothesis_action`
#'   and `hypothesis_factor`.
#' @source Built by `data-raw/fx_survey_adjust.R` from the audit in the project
#'   folder `05_Data-and-results/scripts/fx_audit.R`.
"fx_survey_adjust"

#' Simulated WBES-style firm data
#'
#' 2,400 simulated firms in 12 real WBES surveys, in the layout of the treated
#' Standardized Dataset (`ComprehData5`). **No real firm data.** As in
#' `ComprehData5`, items not asked in a survey are filled with 0, so the data
#' show why [wbes_mask_not_asked()] is needed. Sales are in local currency at
#' the real exchange rates. The data-generating process is stored in
#' `attr(wbes_example, "truth")`.
#'
#' @format A data frame with 2,400 rows: identifiers (`idstd`, `CNTname`, `iso3`,
#'   `year`, `survey`, `wb_region`, `strata`, `sector_MS`, `size`, `wt_rs`),
#'   performance items (`Sales`, `Sales3`, `l1`, `l2`, `d3c`,
#'   `CapcityUtilzation`), controls (`nyearsOper`, `MangYrExpSect`, `femOwner`) and
#'   strategy items (`ChecAndORSavAccOwnshp`, `OverDraftFacility`, `k8` with raw
#'   coding 1 = yes and 2 = no, `iCert`, `web`, `RnDSpendgly`, `ForgLicenTechUse`,
#'   `formTraining`, `extAudit`, `PerfIndMonitorg`, `xtionProvisTarg`,
#'   `PerfBonusTarg`, `C02Monitoring`, `EnergMgtMeas3y`, `OutputInnov3y`,
#'   `ProcessInnov3y`).
#' @source Simulated by `data-raw/wbes_example.R`.
"wbes_example"
