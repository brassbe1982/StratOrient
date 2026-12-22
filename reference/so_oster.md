# Coefficient-stability bounds for configuration effects

Bounds on each configuration's effect under selection on unobservables,
in the spirit of Oster (2019). For each arm, on the two-arm subsample
(arm and baseline), the effect is estimated by weighted least squares
without controls (`beta_short`, `R2_short`) and with the controls and
fixed effects of
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
(`beta_controls`, `R2_controls`). The bias-adjusted effect is
`beta_star = beta_controls - delta (beta_short - beta_controls) (Rmax - R2_controls) / (R2_controls - R2_short)`,
and `delta_zero` is the relative degree of selection on unobservables
(relative to observables) that would make the effect zero.

## Usage

``` r
so_oster(
  data,
  spec,
  outcome,
  arms = NULL,
  baseline = NULL,
  controls = NULL,
  factors = NULL,
  top = NULL,
  weights = "w",
  delta = 1,
  rmax_mult = 1.3
)
```

## Arguments

- data:

  A data frame with the configuration column.

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- outcome:

  Outcome column.

- arms, baseline:

  Arms and baseline (defaults as in
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)).

- controls, factors, top:

  Covariates, see
  [`so_covariates()`](https://brassbe1982.github.io/StratOrient/reference/so_covariates.md)
  (defaults from `spec$settings`).

- weights:

  Weight column. Default `"w"`.

- delta:

  Relative degree of selection on unobservables. Default 1 (as much
  selection on unobservables as on observables).

- rmax_mult:

  `Rmax = min(1, rmax_mult * R2_controls)`. Default 1.3 (Oster's
  suggestion from randomised studies).

## Value

Data frame, one row per arm: `n`, `beta_short`, `R2_short`,
`beta_controls`, `R2_controls`, `Rmax`, `beta_star`, `delta_zero`, and
`robust` (`TRUE` when `beta_star` has the sign of `beta_controls` and
`|delta_zero| > 1`).

## References

Oster, E. (2019). Unobservable selection and coefficient stability:
Theory and evidence. *Journal of Business & Economic Statistics*, 37(2),
187-204.
[doi:10.1080/07350015.2016.1227711](https://doi.org/10.1080/07350015.2016.1227711)

## Examples

``` r
s <- so_sim(n = 3000, seed = 6)
so_oster(s, attr(s, "spec"), "y")
#>     arm baseline outcome    n beta_short   R2_short beta_controls R2_controls
#> 1 0_0_1    0_0_0       y  972  0.5583825 0.03325152     0.1808006   0.5139167
#> 2 0_1_0    0_0_0       y  949  0.7991521 0.06488446     0.3001648   0.5270535
#> 3 0_1_1    0_0_0       y  988  1.1928712 0.14702690     0.3249189   0.5803802
#> 4 1_0_0    0_0_0       y  950  0.6183630 0.04148364     0.4380340   0.5223617
#> 5 1_0_1    0_0_0       y  945  1.1310013 0.12716919     0.4206084   0.5663591
#> 6 1_1_0    0_0_0       y  937  1.3954589 0.16840320     0.5308950   0.5856188
#> 7 1_1_1    0_0_0       y 1321  1.9261443 0.33141858     0.7503923   0.6631413
#>        Rmax   beta_star delta_zero robust
#> 1 0.6680918  0.05968990  1.4928541   TRUE
#> 2 0.6851696  0.12945264  1.7583093   TRUE
#> 3 0.7544943 -0.02380965  0.9317244  FALSE
#> 4 0.6790701  0.37926836  7.4539162   TRUE
#> 5 0.7362668  0.14578135  1.5304477   TRUE
#> 6 0.7613044  0.16683506  1.4582627   TRUE
#> 7 0.8620837  0.04526450  1.0641933   TRUE
```
