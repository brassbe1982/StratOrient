# Undo firm-level imputation using the raw file

The treatment of `ComprehData5` replaced every missing or negative
answer (don't know, refusal, does not apply, not asked) with one median
computed over all surveys pooled, or with "No" for yes/no items, or with
0 for some items. For sales (`d2`) this affects 8.7% of firms, which all
received 17,279,000 in whatever their local currency; for sales three
years ago (`n3`) 18.3%; for labour cost (`n2a`) 11.2%.
`wbes_mask_imputed()` compares each value with the raw Standardized
Dataset and sets it to `NA` wherever a source item is missing or
negative in the raw file. It supersedes
[`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md),
which works at survey level and does not need the raw file.

## Usage

``` r
wbes_mask_imputed(data, raw, vars = NULL, by = "idstd", verbose = TRUE)
```

## Arguments

- data:

  A treated data frame with the firm identifier `by`.

- raw:

  The raw data (a data frame or a path for
  [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)).
  Only the identifier and the needed source items are used.

- vars:

  Columns to check: raw item codes or derived names in
  [wbes_derived](https://brassbe1982.github.io/StratOrient/reference/wbes_derived.md).
  Default: every recognised column of `data`.

- by:

  Firm identifier. Default `"idstd"`.

- verbose:

  Print a summary. Default `TRUE`.

## Value

`data` with imputed values set to `NA` and the attribute
`"imputed_report"` (values masked per column).

## Examples

``` r
raw <- data.frame(idstd = wbes_example$idstd[1:4], d2 = c(5e6, -9, NA, 2e6))
m <- wbes_mask_imputed(wbes_example[1:4, ], raw, vars = "Sales")
#> Imputed values set to NA (missing or negative in the raw file):
#>   Sales                               2
m$Sales
#> [1]  50778900        NA        NA 211077800
attr(m, "imputed_report")
#>   variable source_items n_masked
#> 1    Sales           d2        2
```
