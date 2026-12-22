# Significance stars

Significance stars

## Usage

``` r
so_stars(tstat)
```

## Arguments

- tstat:

  Numeric vector of t (or z) statistics.

## Value

Character vector: `"***"` for `|t| >= 2.576`, `"**"` for 1.960, `"*"`
for 1.645, `""` otherwise or when `NA`.

## Examples

``` r
so_stars(c(3, 2, 1.7, 0.5, NA))
#> [1] "***" "**"  "*"   ""    ""   
```
