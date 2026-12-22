# Overlap, balance and placebo diagnostics for configuration effects

Checks that support the causal reading of
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md):

- `so_overlap()`: for each arm, a logistic propensity score (arm versus
  baseline, on the two-arm subsample, the covariates of
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md));
  reports its range, the share of firms outside `[clip, 1 - clip]`
  (whose weights are trimmed by the estimators) and the effective sample
  sizes of the inverse-probability weights;

- `so_balance()`: standardised mean differences of the covariates
  between arm and baseline, raw and after inverse-probability weighting
  (\|SMD\| below 0.1 is the usual benchmark);

- `so_placebo()`: effects on outcomes that the configuration cannot have
  caused (for example firm size at start-up); clearly non-zero placebo
  effects indicate remaining confounding.

## Usage

``` r
so_overlap(
  data,
  spec,
  arms = NULL,
  baseline = NULL,
  controls = NULL,
  factors = NULL,
  top = NULL,
  weights = "w",
  clip = 0.05
)

so_balance(
  data,
  spec,
  arm,
  baseline = NULL,
  controls = NULL,
  factors = NULL,
  top = NULL,
  weights = "w"
)

so_placebo(data, spec, placebo, ...)
```

## Arguments

- data:

  A data frame with the configuration column.

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- arms, baseline:

  Arms and baseline. Defaults: those of `spec$design`, or the
  no-component configuration against all others.

- controls, factors, top:

  Covariates, as in
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  (defaults from `spec$settings`).

- weights:

  Weight column. Default `"w"`.

- clip:

  Clipping bound used by the estimators. Default 0.05.

- arm:

  A single arm for `so_balance()`.

- placebo:

  Placebo outcome columns.

- ...:

  Passed to
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  (for `so_placebo()`).

## Value

`so_overlap()`: data frame, one row per arm: `n`, `n_arm`, propensity
quantiles (`ps_min`, `ps_p05`, `ps_median`, `ps_p95`, `ps_max`),
`share_clipped`, `ess_arm`, `ess_baseline` (effective sample sizes of
the weighted groups).

`so_balance()`: data frame with `covariate`, `mean_arm`,
`mean_baseline`, `smd_raw`, `smd_weighted`.

`so_placebo()`: the
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
results for the placebo outcomes, with `flag = TRUE` where
`|t| >= 1.96`.

## Examples

``` r
s <- so_sim(n = 2000, seed = 4)
spec <- attr(s, "spec")
so_overlap(s, spec)
#>     arm baseline   n n_arm       ps_min     ps_p05 ps_median    ps_p95
#> 1 0_0_1    0_0_0 640   196 0.0341132210 0.11486837 0.2872637 0.5844719
#> 2 0_1_0    0_0_0 620   176 0.0451185399 0.10174276 0.2586400 0.5542717
#> 3 0_1_1    0_0_0 619   175 0.0010553324 0.02580473 0.2035393 0.7629129
#> 4 1_0_0    0_0_0 644   200 0.0560239645 0.10475377 0.2955461 0.5601316
#> 5 1_0_1    0_0_0 628   184 0.0024468545 0.03473183 0.2253531 0.7562850
#> 6 1_1_0    0_0_0 649   205 0.0050969984 0.04055311 0.2587146 0.7687256
#> 7 1_1_1    0_0_0 864   420 0.0008414047 0.04905343 0.4680389 0.9509895
#>      ps_max share_clipped   ess_arm ess_baseline
#> 1 0.7466732    0.00312500 116.42327    333.09690
#> 2 0.7068043    0.00483871 109.73174    339.52832
#> 3 0.9756602    0.11631664  37.70958    283.88616
#> 4 0.7646873    0.00000000 130.39605    338.08261
#> 5 0.9476473    0.07961783  79.83267    271.23235
#> 6 0.9751932    0.07241911  92.29403    308.45014
#> 7 0.9949961    0.10416667 173.02030     89.02531
head(so_balance(s, spec, arm = "1_1_1"))
#>   covariate  mean_arm mean_baseline      smd_raw smd_weighted
#> 1        x1 0.5187695    -0.6083516  1.275731991  -0.04305888
#> 2        x2 0.2089068    -0.2612035  0.467673236   0.04064521
#> 3        x3 0.2670882     0.2683654 -0.002884362   0.05980774
#> 4 sec_colS2 0.1476170     0.1496855 -0.005814478   0.07494371
#> 5 sec_colS3 0.1388808     0.1152526  0.070990230   0.05930184
#> 6 sec_colS4 0.1358096     0.1414394 -0.016292791  -0.01581377
so_placebo(s, spec, "x3", method = "dr", arms = "1_1_1", learner = so_learner_lm(),
           controls = c("x1", "x2"))
#>   config outcome         ATE         SE      tstat   n  SE_design   clipped
#> 1  1_1_1      x3 -0.01179181 0.04896642 -0.2408143 864 0.05203625 0.1064815
#>    flag
#> 1 FALSE
```
