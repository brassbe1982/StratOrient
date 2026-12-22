# WBES country names and ISO3 codes

Maps every economy name used in the Standardized Dataset to an ISO3
code. Five economies appear under two spellings (for example
`"Saudi Arabia"` and `"SaudiArabia"`).

## Usage

``` r
wbes_countries
```

## Format

A data frame with columns `raw_name`, `iso3`, `country` (standard
English name) and `wb_region`.

## Source

Built by `data-raw/wbes_metadata.R` with 'countrycode'.
