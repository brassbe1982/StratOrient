# WBES surveys in the Standardized Dataset

One row per survey (economy and year): 471 surveys of 181 economies,
2006-2026.

## Usage

``` r
wbes_surveys
```

## Format

A data frame with columns `iso3`, `country`, `year`, `wb_region` (WBES
region: AFR, EAP, ECA, LAC, MNA, SAR; `"NA"` = North America),
`region_raw` (region label in the file), `n_firms` and `raw_names`
(spelling of the economy in the file).

## Source

World Bank Enterprise Surveys; built by `data-raw/wbes_metadata.R`.
