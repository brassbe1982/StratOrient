# Item availability by WBES survey

For each survey (economy and year) and item, the share of firms with a
non-missing answer in the raw (pre-imputation) Standardized Dataset. In
the raw files an item that was not asked is system missing, so a share
near 0 means "not asked". Pairs with share 0 are omitted.

## Usage

``` r
wbes_availability
```

## Format

A data frame with columns `iso3`, `year`, `item`, `share_asked`.

## Source

Built by `data-raw/wbes_metadata.R` from the raw Standardized Dataset
(`df.rda`, 292,314 firms). Aggregate metadata; no firm data.
