# Winsorise a numeric vector

Caps values below and above the given quantiles, optionally within
groups (for example within each estimation sample, as in the legacy
studies).

## Usage

``` r
so_winsorize(x, probs = c(0.01, 0.99), by = NULL)
```

## Arguments

- x:

  Numeric vector.

- probs:

  Lower and upper quantile probabilities, default `c(0.01, 0.99)`.

- by:

  Optional grouping vector of the same length as `x`; quantiles are
  computed within each group.

## Value

Numeric vector of the same length as `x`, with attribute `"limits"` (a
matrix of lower and upper limits, one row per group).

## Examples

``` r
x <- c(-100, 1:98, 1000)
range(so_winsorize(x))
#> [1]  -0.01 107.02
```
