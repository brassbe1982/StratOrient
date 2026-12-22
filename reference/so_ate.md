# Causal effects of orientation configurations

Estimates the average effect of each configuration (arm) relative to a
baseline configuration, separately for each arm on the two-arm
subsample, with cross-fitting:

- `"dr"`: augmented inverse-probability weighting (doubly robust).
  Outcome models from `learner`, fitted on baseline and arm firms
  separately; the propensity score from a logistic regression
  (`ps_dr = "glm"`, as in the series) or from `learner`; clipped to
  `[clip, 1 - clip]`.

- `"dml"`: double machine learning, partialling out: outcome and
  treatment residualised on the covariates, effect from the weighted
  residual-on-residual moment.

## Usage

``` r
so_ate(
  data,
  spec,
  outcomes,
  method = c("dr", "dml"),
  panel = c("primary", "interaction"),
  baseline = NULL,
  arms = NULL,
  weights = "w",
  controls = NULL,
  factors = NULL,
  top = NULL,
  folds = 3L,
  clip = 0.05,
  seed = 42L,
  learner = so_learner_ranger(),
  ps_dr = c("glm", "learner"),
  id = "firm_id",
  label = "",
  trim = NULL,
  cluster = NULL,
  clip_se = FALSE
)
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

- method:

  `"dr"` or `"dml"`.

- panel:

  `"primary"` (default; baseline and arms of `spec$design`, or the
  no-component configuration against all others) or `"interaction"` (the
  design's interaction panel, for example firms with an account in
  FIVI).

- baseline, arms:

  Override the panel's baseline and arms.

- weights:

  Weight column. Default `"w"`.

- controls, factors, top:

  Covariates, see
  [`so_covariates()`](https://brassbe1982.github.io/StratOrient/reference/so_covariates.md).
  Defaults from `spec$settings` (the legacy studies: four firm controls,
  top-20 sectors and top-15 countries).

- folds:

  Number of cross-fitting folds. Default 3.

- clip:

  Propensity-score clipping bound. Default 0.05. Where the propensity is
  clipped, the AIPW score is no longer orthogonal to the error of the
  outcome models, so the influence-value standard errors can be wrong in
  either direction. The results report the share of clipped firms
  (`clipped`); when it is large, check the standard errors with
  [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
  (survey bootstrap) or use trimming or
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md).

- seed:

  Seed for the fold split, set with
  [`set.seed()`](https://rdrr.io/r/base/Random.html) before each arm and
  outcome (as in the series). Default 42; `NULL` leaves the random
  number generator untouched.

- learner:

  An
  [`so_learner_ranger()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  or
  [`so_learner_lm()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  object.

- ps_dr:

  Propensity model for `"dr"`: `"glm"` (default) or `"learner"`.

- id:

  Firm identifier column, used to align influence values across arms.
  Created from row numbers if absent. Default `"firm_id"`.

- label:

  Optional sample label stored in the result.

- trim:

  Optional trimming bound (for example 0.1): firms whose cross-fitted
  propensity score lies outside `[trim, 1 - trim]` are dropped before
  the effect is averaged (Crump, Hotz, Imbens and Mitnik, 2009), so the
  estimate refers to the population with overlap. Default `NULL` (no
  trimming; the propensity is only clipped, as in the series). `n`
  reports the firms kept.

- cluster:

  Optional cluster column (for example `"survey"`). When given,
  cluster-robust standard errors `SE_cluster` are added with
  [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md);
  the recommended standard errors for WBES data, where firms are sampled
  survey by survey. Default `NULL` (results as without the argument).

- clip_se:

  Experimental: add the first-order term that clipping adds for linear
  outcome models
  ([`so_learner_lm()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md),
  no trimming) to the influence values. `FALSE` (default): no term.
  `TRUE` or `"crossfit"`: the cross-fit-exact term, which follows the
  cross-fitting exactly (in every fold, the outcome model's own Gram
  matrix and in-sample residuals; the term sums to zero within each
  fit). `"full"`: the approximation of version 0.0.0.9010 (one
  full-sample Gram matrix, out-of-fold residuals), kept for comparison.
  The term restores calibration in simulations with few covariates and a
  correct outcome model; with many factor controls and small treated
  groups check it against
  [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
  with `cluster`.

## Value

An object of class `"so_ate"`: `results` (one row per arm and outcome:
`ATE`, `SE`, `tstat`, `n`, `SE_design`, `clipped` (share of the
two-configuration sample whose cross-fitted propensity lies outside
`[clip, 1 - clip]`), and `SE_cluster` when `cluster` is given), `psi`
(influence values by outcome and arm), and the settings used.

## Details

Survey weights enter the moments (normalised to mean 1 within the
subsample); standard errors come from the firm-level influence values,
which are stored for
[`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md).
`SE` follows the WBES strategy-index series, `sqrt(mean(W psi^2) / n)`;
`SE_design`, `sqrt(mean(W^2 psi^2) / n)`, is the linearisation variance
of the weighted moment and is larger when weights vary (by about the
Kish design effect). With `"dml"` and heterogeneous effects the estimand
is an overlap-weighted average effect, not the average effect.

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN), ]
fit <- so_ate(d, spec, "lnSales_usd", method = "dml", weights = "wt_rs",
              controls = c("nyearsOper", "l1", "femOwner"),
              factors = c(sector = "sector_MS", country = "CNTname"), top = c(3, 12),
              learner = so_learner_lm())
fit
#> <so_ate> DML effects vs 0_0_0 (primary panel)
#>    FIN     outcome   ATE     SE tstat    n SE_design clipped stars
#>  0_0_1 lnSales_usd 0.174 0.1686  1.03  224    0.1725  0.1696      
#>  0_1_0 lnSales_usd 0.464 0.1482  3.13  246    0.1752  0.0650   ***
#>  0_1_1 lnSales_usd 1.119 0.2986  3.75  212    0.2672  0.6509   ***
#>  1_0_0 lnSales_usd 0.396 0.0760  5.21 1005    0.0959  0.0448   ***
#>  1_0_1 lnSales_usd 0.892 0.0968  9.22  566    0.1326  0.0972   ***
#>  1_1_0 lnSales_usd 0.944 0.0867 10.89  707    0.1221  0.1202   ***
#>  1_1_1 lnSales_usd 1.413 0.1088 12.98  562    0.1520  0.2367   ***
```
