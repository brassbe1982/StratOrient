# Weighted mean outcomes by configuration

Weighted mean and standard error of each outcome within each
configuration of an orientation index. Standard errors use the Kish
effective sample size, `SE = sqrt(v / n_eff)` with `v` the weighted
variance and `n_eff = (sum w)^2 / sum w^2`, as in the WBES
strategy-index series.

## Usage

``` r
so_wmeans(data, spec, outcomes, weights = "w", small = 100L)
```

## Arguments

- data:

  A data frame with the configuration column (see
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)).

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- outcomes:

  Outcome columns.

- weights:

  Weight column. Default `"w"`; use `NULL` for unweighted means.

- small:

  Small-cell threshold used for the `small` flag. Default 100.

## Value

A data frame of class `"so_wmeans"`: one row per configuration with the
index name column, `n`, `<outcome>_mean`, `<outcome>_se`, `label` and
`small`. The attributes `spec` and `outcomes` are used by
[`so_dominance()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md).

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
wm <- so_wmeans(d, spec, c("lnSales_usd", "sales_growth"), weights = "wt_rs", small = 30)
wm[, 1:6]
#>     FIN   n lnSales_usd_mean lnSales_usd_se sales_growth_mean sales_growth_se
#> 1 0_0_0 187         12.65977     0.09742580     -0.0007734598     0.012319377
#> 2 0_0_1  37         13.22688     0.27872015     -0.0303399029     0.031818848
#> 3 0_1_0  59         13.55668     0.26855024      0.0082324395     0.021203169
#> 4 0_1_1  25         14.64589     0.36240388      0.0200194558     0.030297058
#> 5 1_0_0 818         13.26602     0.05738595      0.0164616778     0.005870197
#> 6 1_0_1 379         14.04717     0.09931803      0.0318086509     0.007902396
#> 7 1_1_0 520         14.04060     0.08269468      0.0417171438     0.007165037
#> 8 1_1_1 375         15.00024     0.11102070      0.0561582137     0.008595760
```
