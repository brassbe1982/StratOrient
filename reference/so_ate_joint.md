# Joint multi-valued AIPW estimation of configuration effects

Estimates the mean potential outcome of every configuration on one
population (all firms), by cross-fitted augmented inverse-probability
weighting for a multi-valued treatment (Cattaneo, 2010):
`psi_s = mu_s(X) + 1{S = s} (Y - mu_s(X)) / e_s(X)`, where `e_s(X)` is
the generalised propensity score (probability of configuration `s` given
the covariates) and `mu_s(X)` the outcome model of configuration `s`.
Effects are differences from the baseline,
`tau_s = theta_s - theta_baseline`, and all of them, and any contrast of
them (for example superadditivity), refer to the same population, unlike
the pairwise estimators of
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md),
whose arms each use their own two-arm subsample.

## Usage

``` r
so_ate_joint(
  data,
  spec,
  outcomes,
  baseline = NULL,
  weights = "w",
  controls = NULL,
  factors = NULL,
  top = NULL,
  folds = 3L,
  clip = 0.01,
  seed = 42L,
  learner = so_learner_ranger(),
  ps = c("multinom", "learner"),
  trim = NULL,
  id = "firm_id",
  label = "",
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

- baseline:

  Baseline configuration. Default: the first configuration of `spec`
  (`0_..._0`).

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

  Lower bound for the generalised propensity scores. Default 0.01.
  `results` report the share of firms whose generalised propensity of
  the arm is clipped (`clipped`); see
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  on what clipping does to the standard errors.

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

- ps:

  Generalised propensity model: `"multinom"` (multinomial logit with
  'nnet', the default when it is installed) or `"learner"`
  (one-versus-rest probabilities from `learner`, normalised to sum to
  one).

- trim:

  Optional: drop firms whose smallest generalised propensity is below
  `trim` (the multi-valued overlap rule of Crump et al., 2009); the
  estimates then refer to the population with overlap. Default `NULL`.

- id:

  Firm identifier column, used to align influence values across arms.
  Created from row numbers if absent. Default `"firm_id"`.

- label:

  Optional sample label stored in the result.

- cluster:

  Optional cluster column (for example `"survey"`). When given,
  cluster-robust standard errors `SE_cluster` are added with
  [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md);
  the recommended standard errors for WBES data, where firms are sampled
  survey by survey. Default `NULL` (results as without the argument).

- clip_se:

  Experimental clipping term for linear outcome models (`FALSE`, `TRUE`
  or `"crossfit"`, `"full"`); see
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md).
  Default `FALSE`.

## Value

An object of class `"so_ate"` (method `"aipw_joint"`, panel `"joint"`),
usable with
[`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md),
[`so_evalue()`](https://brassbe1982.github.io/StratOrient/reference/so_evalue.md)
and
[`so_agreement()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md),
with the additional element `means` (mean potential outcome of every
configuration, with standard errors). With `cluster`, `results` and
contrasts get `SE_cluster` (see
[`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md));
`means` keeps `SE` and `SE_design`.

## References

Cattaneo, M. D. (2010). Efficient semiparametric estimation of
multi-valued treatment effects under ignorability. *Journal of
Econometrics*, 155(2), 138-154.
[doi:10.1016/j.jeconom.2009.09.023](https://doi.org/10.1016/j.jeconom.2009.09.023)

## Examples

``` r
s <- so_sim(n = 3000, seed = 21)
spec <- attr(s, "spec")
fit <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
fit
#> <so_ate> AIPW_JOINT effects vs 0_0_0 (joint panel)
#>  config outcome     ATE     SE  tstat    n SE_design  clipped stars
#>   0_0_1       y -0.1499 0.1232 -1.217 3000     0.153 0.005667      
#>   0_1_0       y  0.0459 0.0987  0.465 3000     0.121 0.002333      
#>   0_1_1       y  0.0224 0.1069  0.210 3000     0.128 0.000667      
#>   1_0_0       y  0.3503 0.1032  3.396 3000     0.119 0.002333   ***
#>   1_0_1       y  0.2639 0.1244  2.122 3000     0.162 0.003000    **
#>   1_1_0       y  0.4033 0.1013  3.980 3000     0.120 0.002667   ***
#>   1_1_1       y  0.5556 0.0881  6.304 3000     0.110 0.012000   ***
so_contrast_test(fit, so_contrast_superadditivity(3))
#>   Contrast  Estimator Sample outcome ATE_joint Sum_single   Surplus        SE
#> 1          AIPW_JOINT              y  0.555621  0.2463286 0.3092924 0.2082199
#>          z         p SE_design z_design  SE_indep sig
#> 1 1.485413 0.1374345 0.2537467 1.218902 0.2081848    
```
