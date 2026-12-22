# Read WBES data files

`wbes_read_standardized()` reads the WBES Standardized Dataset, either a
treated file such as `ComprehData5` (`.csv`, `.rda`/`.RData`, `.rds`) or
a raw Stata file (`.dta`). `wbes_read_gem()` reads the 2019-2020 Europe,
Central Asia and MENA extract with the Green Economy Module
(`WBES_ECA_MENA_datF*.csv`). Both add the survey identifiers of
[`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md).

## Usage

``` r
wbes_read_standardized(path, select = NULL, prepare = TRUE)

wbes_read_gem(path, select = NULL, prepare = TRUE)
```

## Arguments

- path:

  Path to the data file.

- select:

  Optional character vector of columns to read (csv only; the identifier
  columns are always kept).

- prepare:

  Logical; add `iso3`, `survey` and `wb_region` with
  [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md).
  Default `TRUE`.

## Value

A data frame.

## Details

Large csv files are read with 'data.table' when it is installed, and
with [`utils::read.csv()`](https://rdrr.io/r/utils/read.table.html)
otherwise; `.dta` files need 'haven'. Value labels of Stata files are
removed, so that coded answers stay numeric (1 = yes, 2 = no, negative
codes for don't know, refusal and does not apply).

## Examples

``` r
f <- tempfile(fileext = ".csv")
utils::write.csv(wbes_example[1:20, ], f, row.names = FALSE)
d <- wbes_read_standardized(f)
#> Warning: Some columns are type 'integer64' but package bit64 is not installed. Those columns will print as strange looking floating point data. There is no need to reload the data. Simply install.packages('bit64') to obtain the integer64 print method and print the data again.
head(d[, c("CNTname", "iso3", "year", "survey")])
#>   CNTname iso3 year   survey
#> 1   Kenya  KEN 2013 KEN_2013
#> 2   Kenya  KEN 2013 KEN_2013
#> 3   Kenya  KEN 2013 KEN_2013
#> 4   Kenya  KEN 2013 KEN_2013
#> 5   Kenya  KEN 2013 KEN_2013
#> 6   Kenya  KEN 2013 KEN_2013
```
