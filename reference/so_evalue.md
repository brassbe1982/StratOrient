# E-values for configuration effects

Sensitivity of each effect to unmeasured confounding (VanderWeele and
Ding, 2017): the minimum strength of association, on the risk-ratio
scale, that a confounder would need with both the configuration and the
outcome to explain the effect away. Binary outcomes:
`RR = (p0 + ATE) / p0` with `p0` the weighted mean in the baseline
configuration (`NA` when `p0 + ATE <= 0`). Continuous outcomes:
`RR = exp(0.91 ATE / SD(Y))`, with `SD(Y)` the weighted standard
deviation in `data`. `E = RR + sqrt(RR (RR - 1))` after inverting
`RR < 1`; `E_CI` uses the confidence limit closest to the null (1 when
the interval includes 0).

## Usage

``` r
so_evalue(
  fit,
  data,
  binary = NULL,
  continuous = NULL,
  weights = fit$settings$weights
)
```

## Arguments

- fit:

  An
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  result.

- data:

  The sample used for `fit` (for `p0` and `SD(Y)`).

- binary:

  Binary outcomes of `fit`. Default: outcomes whose values are 0/1.

- continuous:

  Continuous outcomes. Default: none.

- weights:

  Weight column. Default: the weights of `fit`.

## Value

Data frame with `Estimator`, `Sample`, `outcome`, configuration, `ATE`,
`SE`, `p0` (`SD(Y)` for continuous outcomes), `RR`, `E`, `E_CI`.

## References

VanderWeele, T. J. and Ding, P. (2017). Sensitivity analysis in
observational research: introducing the E-value. *Annals of Internal
Medicine*, 167(4), 268-274.
[doi:10.7326/M16-2607](https://doi.org/10.7326/M16-2607)

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN) & !is.na(d$product_innov), ]
fit <- so_ate(d, spec, c("product_innov", "lnSales_usd"), method = "dml",
              weights = "wt_rs", controls = c("nyearsOper", "l1"),
              factors = c(country = "CNTname"), top = 12, learner = so_learner_lm())
so_evalue(fit, d, binary = "product_innov", continuous = "lnSales_usd")
#>    Estimator Sample   FIN       outcome         ATE         SE        p0
#> 1        DML        0_0_1   lnSales_usd  0.51388441 0.19191768 1.4556673
#> 2        DML        0_1_0   lnSales_usd  0.53324698 0.15910516 1.4556673
#> 3        DML        0_1_1   lnSales_usd  1.33326321 0.28819694 1.4556673
#> 4        DML        1_0_0   lnSales_usd  0.42634890 0.07959596 1.4556673
#> 5        DML        1_0_1   lnSales_usd  0.86072374 0.09646721 1.4556673
#> 6        DML        1_1_0   lnSales_usd  1.01831260 0.09222176 1.4556673
#> 7        DML        1_1_1   lnSales_usd  1.43750663 0.12100781 1.4556673
#> 8        DML        0_0_1 product_innov -0.10087371 0.09659361 0.1551634
#> 9        DML        0_1_0 product_innov  0.15957590 0.06954002 0.1551634
#> 10       DML        0_1_1 product_innov  0.08507858 0.09544779 0.1551634
#> 11       DML        1_0_0 product_innov  0.06236569 0.03278159 0.1551634
#> 12       DML        1_0_1 product_innov  0.13330826 0.03930123 0.1551634
#> 13       DML        1_1_0 product_innov  0.15162714 0.03828235 0.1551634
#> 14       DML        1_1_1 product_innov  0.23317683 0.04748300 0.1551634
#>           RR        E     E_CI
#> 1  1.3788519 2.101611 1.402960
#> 2  1.3956434 2.138730 1.561333
#> 3  2.3013133 4.031842 2.615109
#> 4  1.3054254 1.936860 1.651051
#> 5  1.7127072 2.817542 2.412851
#> 6  1.8900265 3.187013 2.765831
#> 7  2.4562775 4.347579 3.656399
#> 8  0.3498873 5.162508 1.000000
#> 9  2.0284377 3.472779 1.565380
#> 10 1.5483160 2.469710 1.000000
#> 11 1.4019355 2.152594 1.000000
#> 12 1.8591475 3.122984 2.065731
#> 13 1.9772094 3.367226 2.352298
#> 14 2.5027823 4.442147 3.213849
```
