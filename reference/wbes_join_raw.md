# Bring raw WBES items into a treated data frame

Some items needed for analysis are missing from, or wrongly derived in,
the treated file `ComprehData5`: the yes/no credit item `k8` is absent
(its column `LineCredORLoanFinInst` actually holds `k82`, see
[wbes_derived](https://brassbe1982.github.io/StratOrient/reference/wbes_derived.md)),
and the original sampling weight `wt` (needed for population weighting)
was dropped. `wbes_join_raw()` joins such items from the raw
Standardized Dataset by the firm identifier.

## Usage

``` r
wbes_join_raw(data, raw, items, by = "idstd", recode_binary = TRUE)
```

## Arguments

- data:

  A data frame with the identifier column `by`.

- raw:

  The raw data: a data frame, or a path read with
  [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
  (for example `df.rda` or the `.dta` file).

- items:

  Raw item codes to join, for example `c("k8", "wt")`.

- by:

  Firm identifier. Default `"idstd"`.

- recode_binary:

  Recode yes/no items from 1/2 to 1/0 (negative codes and other values
  become `NA`). Default `TRUE`; the original values are kept in
  `<item>_code`.

## Value

`data` with the joined items. A joined item whose name already exists in
`data` gets the suffix `_raw`. The attribute `"join_report"` gives the
number of matched firms.

## Examples

``` r
raw <- data.frame(idstd = wbes_example$idstd[1:5], k8 = c(1, 2, -9, 1, 2),
                  wt = c(10, 20, 5, 8, 12))
ex <- wbes_example[1:6, c("idstd", "CNTname", "year")]
j <- wbes_join_raw(ex, raw, items = c("k8", "wt"))
j[, c("idstd", "k8", "k8_code", "wt")]
#>    idstd k8 k8_code wt
#> 1 900001  1       1 10
#> 2 900002  0       2 20
#> 3 900003 NA      -9  5
#> 4 900004  1       1  8
#> 5 900005  0       2 12
#> 6 900006 NA      NA NA
```
