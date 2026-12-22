# Which WBES items were asked in which survey

In treated files such as `ComprehData5`, an item that was not asked in a
survey wave was imputed (as "No" for yes/no items, or as the median), so
it cannot be told apart from a real answer. `wbes_mask_not_asked()` uses
the shipped table
[wbes_availability](https://brassbe1982.github.io/StratOrient/reference/wbes_availability.md)
to set such values back to `NA`. `wbes_asked()` looks up whether items
were asked, and `wbes_coverage()` summarises the coverage of items
across surveys.

## Usage

``` r
wbes_mask_not_asked(data, vars = NULL, threshold = 0.5, verbose = TRUE)

wbes_asked(item, iso3, year, threshold = 0.5)

wbes_coverage(items, threshold = 0.5, by = NULL)
```

## Arguments

- data:

  A data frame with `iso3` and `year` (see
  [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md)).

- vars:

  Columns to mask. Raw item codes (for example `"r2"`) and the derived
  `ComprehData5` names in
  [wbes_derived](https://brassbe1982.github.io/StratOrient/reference/wbes_derived.md)
  (for example `"PerfIndMonitorg"`) are recognised. Default: every
  recognised column.

- threshold:

  An item counts as asked in a survey when at least this share of the
  survey's firms has a non-missing answer. Default `0.5`.

- verbose:

  Print a summary of what was masked. Default `TRUE`.

- item:

  A single raw item code, for example `"ge7"`.

- iso3, year:

  Vectors of ISO3 codes and survey years (recycled).

- items:

  Character vector of raw item codes.

- by:

  Optional grouping for `wbes_coverage()`: `"wb_region"` gives one row
  per item and region.

## Value

`wbes_mask_not_asked()`: `data` with masked values set to `NA` and the
attribute `"mask_report"` (one row per column: values masked, surveys
masked). `wbes_asked()`: logical vector. `wbes_coverage()`: a data frame
with one row per item.

## Details

A derived column is treated as asked only when all of its source items
were asked. Raw-file convention (verified on the Standardized Dataset):
a question not asked is system missing, while negative codes (-9 don't
know, -8 refusal, -7 does not apply) mean the question was asked.

## Examples

``` r
d <- wbes_mask_not_asked(wbes_example, vars = c("PerfIndMonitorg", "C02Monitoring"))
#> Masked values of items not asked in a survey (set to NA):
#>   PerfIndMonitorg                  1600 values in    8 surveys
#>   C02Monitoring                    1800 values in    9 surveys
attr(d, "mask_report")
#>          variable source_items n_masked surveys_masked
#> 1 PerfIndMonitorg           r2     1600              8
#> 2   C02Monitoring          ge7     1800              9
wbes_asked("ge7", iso3 = "KEN", year = c(2018, 2025))
#> [1] FALSE  TRUE
wbes_coverage(c("k6", "k7", "k8", "r2", "ge7"))
#>   item                                                                    label
#> 1   k6          Does This Establishment Have A Checking And\\Or Saving Account?
#> 2   k7        At This Time, Does This Establishment Have An Overdraft Facility?
#> 3   k8 Establishment Has A Line Of Credit Or Loan From A Financial Institution?
#> 4   r2    Did This Establishment Monitor Any Production Performance Indicators?
#> 5  ge7          Over the last 3 years, establishment monitor its CO2 emissions?
#>   surveys_asked surveys share_surveys firms_asked economies first_year
#> 1           469     471         0.996      289823       181       2006
#> 2           411     471         0.873      248745       168       2006
#> 3           470     471         0.998      290810       181       2006
#> 4           142     471         0.301      115407       107       2018
#> 5           160     471         0.340       96162       160       2021
#>   last_year
#> 1      2026
#> 2      2025
#> 3      2026
#> 4      2026
#> 5      2026
```
