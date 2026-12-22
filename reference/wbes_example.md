# Simulated WBES-style firm data

2,400 simulated firms in 12 real WBES surveys, in the layout of the
treated Standardized Dataset (`ComprehData5`). **No real firm data.** As
in `ComprehData5`, items not asked in a survey are filled with 0, so the
data show why
[`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
is needed. Sales are in local currency at the real exchange rates. The
data-generating process is stored in `attr(wbes_example, "truth")`.

## Usage

``` r
wbes_example
```

## Format

A data frame with 2,400 rows: identifiers (`idstd`, `CNTname`, `iso3`,
`year`, `survey`, `wb_region`, `strata`, `sector_MS`, `size`, `wt_rs`),
performance items (`Sales`, `Sales3`, `l1`, `l2`, `d3c`,
`CapcityUtilzation`), controls (`nyearsOper`, `MangYrExpSect`,
`femOwner`) and strategy items (`ChecAndORSavAccOwnshp`,
`OverDraftFacility`, `k8` with raw coding 1 = yes and 2 = no, `iCert`,
`web`, `RnDSpendgly`, `ForgLicenTechUse`, `formTraining`, `extAudit`,
`PerfIndMonitorg`, `xtionProvisTarg`, `PerfBonusTarg`, `C02Monitoring`,
`EnergMgtMeas3y`, `OutputInnov3y`, `ProcessInnov3y`).

## Source

Simulated by `data-raw/wbes_example.R`.
