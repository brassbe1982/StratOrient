# Covariate matrix for configuration-effect estimation

Builds the numeric covariate matrix used by
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md):
continuous controls plus one-hot dummies for the most frequent
categories of each factor (other categories pooled into `"Other"`, first
level dropped). The top categories are found within `data`, which for
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
is the two-arm estimation subsample, as in the WBES strategy-index
series.

## Usage

``` r
so_covariates(data, controls, factors = NULL, top = c(20L, 15L))
```

## Arguments

- data:

  A data frame.

- controls:

  Continuous control columns.

- factors:

  Named character vector of factor columns, for example
  `c(sector = "stratificationsectorcodex", country = "CNTname")`.

- top:

  Number of top categories kept for each factor (recycled). Default
  `c(20, 15)`.

## Value

A numeric matrix with syntactically valid, unique column names; missing
values are set to 0.

## Examples

``` r
X <- so_covariates(wbes_example, c("nyearsOper", "l1", "femOwner"),
                   c(sector = "sector_MS", country = "CNTname"), top = c(3, 5))
dim(X)
#> [1] 2400   10
```
