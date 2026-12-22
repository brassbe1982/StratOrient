# Descriptive statistics and correlations

`so_describe()` gives mean, standard deviation, median, minimum and
maximum of each variable (Table 1 of the series; unweighted).
`so_correlations()` gives the correlation matrix of index components and
outcomes (Table A3).

## Usage

``` r
so_describe(data, vars, labels = vars, scale = 1)

so_correlations(data, vars, labels = vars, use = "pairwise.complete.obs")
```

## Arguments

- data:

  A data frame.

- vars:

  Columns to describe.

- labels:

  Optional row labels, one per variable.

- scale:

  Optional numeric vector of divisors, one per variable (for example
  `1e6` for sales in millions). Default 1.

- use:

  Passed to [`stats::cor()`](https://rdrr.io/r/stats/cor.html). Default
  `"pairwise.complete.obs"`.

## Value

`so_describe()`: data frame with `Variable`, `Mean`, `SD`, `Median`,
`Min`, `Max`, `N`.

`so_correlations()`: correlation matrix.

## Examples

``` r
so_describe(wbes_example, c("nyearsOper", "l1", "femOwner"))
#>     Variable     Mean         SD Median Min Max    N
#> 1 nyearsOper 18.24250 12.3293160     16   1  80 2400
#> 2         l1 44.48417 66.9495881     17   2 523 2400
#> 3   femOwner  0.32750  0.4693991      0   0   1 2400
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- wbes_outcomes(wbes_example)
d$LOAN01 <- as.integer(d$k8 == 1)
so_correlations(d, c("ChecAndORSavAccOwnshp", "OverDraftFacility", "LOAN01",
                     "lnSales_usd", "sales_growth"))
#>                       ChecAndORSavAccOwnshp OverDraftFacility     LOAN01
#> ChecAndORSavAccOwnshp            1.00000000         0.1055504 0.11234755
#> OverDraftFacility                0.10555043         1.0000000 0.12016598
#> LOAN01                           0.11234755         0.1201660 1.00000000
#> lnSales_usd                      0.19766804         0.3127037 0.30684757
#> sales_growth                     0.08389826         0.1393100 0.08946108
#>                       lnSales_usd sales_growth
#> ChecAndORSavAccOwnshp   0.1976680   0.08389826
#> OverDraftFacility       0.3127037   0.13930997
#> LOAN01                  0.3068476   0.08946108
#> lnSales_usd             1.0000000   0.20240140
#> sales_growth            0.2024014   1.00000000
```
