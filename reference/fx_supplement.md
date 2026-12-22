# Supplementary exchange rates

Rates (local currency per US dollar, period averages) for WBES survey
fiscal years that WDI `PA.NUS.FCRF` does not cover, with their source,
basis and quality class. They are merged into
[fx_wdi](https://brassbe1982.github.io/StratOrient/reference/fx_wdi.md)
only where WDI has no rate.

## Usage

``` r
fx_supplement
```

## Format

A data frame with columns `iso3`, `year` (the rate's calendar year),
`fx`, `currency`, `source`, `basis`, `quality` (`official_national`,
`international_source` or `calculated_official`) and `note`.

## Source

`data-raw/fx_supplement.R`; sources in the `source` column.

## Details

- Taiwan 2023 (31.150) and 2024 (32.108): Central Bank of the Republic
  of China (Taiwan). Most firms in the 2024 survey closed their fiscal
  year in 2023.

- Uzbekistan 2007 and 2008: Penn World Table 7.1 (from IMF International
  Financial Statistics). Uzbekistan 2012: mean of the twelve BIS monthly
  averages. The 2008 and 2013 surveys refer to fiscal 2007 and 2012; WDI
  has 2013 onwards.

- 2024 for Afghanistan, Guinea, Mauritania (UNCTAD country profiles),
  Malawi (Reserve Bank of Malawi TT middle rate) and Somalia (Central
  Bank of Somalia mid-rate). The Somalia 2025 survey is recorded in US
  dollars, so its rate is kept for reference only.
