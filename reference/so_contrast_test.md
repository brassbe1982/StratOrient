# Tests of contrasts, heterogeneity and agreement of configuration effects

`so_contrast_test()` tests a linear contrast of configuration effects
(for example superadditivity) estimated by
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md).
Because the arm-specific estimators share the baseline firms, its
standard error is built from the firm-level influence values:
`phi_i = sum_s c_s sqrt(W_is) psi_is / n_s` and
`SE = sqrt(sum_i phi_i^2)`, which reduces to the arm-level standard
error for a single arm. `SE_design` replaces `sqrt(W)` by `W`
(linearisation of the weighted mean, inflating the variance by the Kish
design effect); `SE_indep` ignores the covariance between arms. When the
fit carries clusters (argument `cluster` of
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md),
or
[`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md)),
`SE_cluster` sums the `W psi / n` terms within clusters before squaring,
`SE_cluster = sqrt(sum_g (sum_{i in g} sum_s c_s W_is psi_is / n_s)^2)`.

## Usage

``` r
so_contrast_test(fit, contrast, outcomes = fit$outcomes, name = "")

so_heterogeneity(fit_a, fit_b)

so_agreement(dr, dml)
```

## Arguments

- fit:

  An
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  result.

- contrast:

  An
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  object; its baseline must be the baseline of `fit`.

- outcomes:

  Outcomes to test. Default: all outcomes of `fit`.

- name:

  Contrast name stored in the result.

- fit_a, fit_b:

  Two
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  results on different samples (for example Europe and MENA and Central
  Asia) with the same method and arms.

- dr, dml:

  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  results with the two estimators on the same sample.

## Value

`so_contrast_test()`: data frame with `Contrast`, `Estimator`, `Sample`,
`outcome`, `ATE_joint` (effect of the positively weighted
configuration), `Sum_single` (minus the weighted sum of the others),
`Surplus` (the contrast), `SE`, `z`, `p`, `SE_design`, `z_design`,
`SE_indep`, `sig`; and `SE_cluster`, `z_cluster` when the fit carries
clusters.

`so_heterogeneity()`: data frame with `ATE_a`, `ATE_b`, `Diff`,
`SE_diff = sqrt(SE_a^2 + SE_b^2)`, `z_het`, `p_het`, `sig_het`.

`so_agreement()`: list with `sign_agreement` (percentage of arm-outcome
pairs with the same sign), `correlation` of the two sets of effects, and
the paired `table`.

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN), ]
args <- list(d, spec, c("lnSales_usd", "sales_growth"), weights = "wt_rs",
             controls = c("nyearsOper", "l1", "femOwner"),
             factors = c(sector = "sector_MS", country = "CNTname"), top = c(3, 12),
             learner = so_learner_lm())
dr <- do.call(so_ate, c(args, method = "dr"))
dml <- do.call(so_ate, c(args, method = "dml"))
so_contrast_test(dml, so_contrast_superadditivity(3))
#>   Contrast Estimator Sample      outcome ATE_joint  Sum_single    Surplus
#> 1                DML         lnSales_usd 1.4125736  1.03342156 0.37915204
#> 2                DML        sales_growth 0.0409506 -0.03645125 0.07740185
#>           SE        z          p  SE_design z_design   SE_indep sig
#> 1 0.25201138 1.504504 0.13245174 0.28253552 1.341962 0.26077895    
#> 2 0.03720025 2.080681 0.03746311 0.04365158 1.773174 0.03792574  **
so_agreement(dr, dml)
#> $sign_agreement
#> [1] 92.85714
#> 
#> $correlation
#> [1] 0.9608881
#> 
#> $table
#>      FIN      outcome          DR         DML agree
#> 1  0_0_1  lnSales_usd  0.45327950  0.17375351  TRUE
#> 2  0_1_0  lnSales_usd  0.34011253  0.46351051  TRUE
#> 3  0_1_1  lnSales_usd  0.70847911  1.11928521  TRUE
#> 4  1_0_0  lnSales_usd  0.39189175  0.39615754  TRUE
#> 5  1_0_1  lnSales_usd  0.77896198  0.89249053  TRUE
#> 6  1_1_0  lnSales_usd  0.87769560  0.94438183  TRUE
#> 7  1_1_1  lnSales_usd  1.29815080  1.41257360  TRUE
#> 8  0_0_1 sales_growth -0.01893652 -0.03563062  TRUE
#> 9  0_1_0 sales_growth -0.03467847 -0.01926229  TRUE
#> 10 0_1_1 sales_growth -0.05252697  0.05497073 FALSE
#> 11 1_0_0 sales_growth  0.01675507  0.01844166  TRUE
#> 12 1_0_1 sales_growth  0.03102569  0.02499403  TRUE
#> 13 1_1_0 sales_growth  0.03841154  0.03265666  TRUE
#> 14 1_1_1 sales_growth  0.03510001  0.04095060  TRUE
#> 
```
