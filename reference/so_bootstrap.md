# Bootstrap standard errors for configuration effects

Resamples firms (or clusters of firms, for example surveys) with
replacement and re-runs the whole estimation, nuisance models included,
on every resample. The bootstrap standard errors therefore include the
variance from estimating the nuisance models, which the
influence-function standard errors can miss when cells are small or many
propensities are clipped (as the Monte Carlo study of the package shows
for DR in rare-adoption designs).

## Usage

``` r
so_bootstrap(
  data,
  spec,
  outcomes,
  estimator = so_ate,
  B = 199L,
  cluster = NULL,
  contrasts = NULL,
  seed = 1L,
  ...
)
```

## Arguments

- data, spec, outcomes:

  As in
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md).

- estimator:

  Estimation function:
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  (default) or
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md).

- B:

  Number of bootstrap replications. Default 199.

- cluster:

  Optional cluster column (resampled as whole clusters).

- contrasts:

  Optional named list of
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  objects, bootstrapped as well.

- seed:

  Seed of the resampling. Default 1.

- ...:

  Passed to `estimator` (for example `method`, `learner`, `controls`).

## Value

A list with `estimates` (the estimate on the full data, bootstrap
standard error, 2.5% and 97.5% percentile limits and the number of valid
replications, for each arm and outcome and each contrast), `fit` (the
full-data fit) and `replicates` (matrix of replicate estimates).

## Examples

``` r
# \donttest{
s <- so_sim(n = 1500, seed = 3)
bt <- so_bootstrap(s, attr(s, "spec"), "y", B = 30, method = "dr",
                   learner = so_learner_lm(),
                   contrasts = list(SA = so_contrast_superadditivity(3)))
bt$estimates
#>   outcome target    estimate   SE_boot       lower     upper B_valid
#> 1       y  0_0_1  0.08512534 0.1957717 -0.25895277 0.3952176      30
#> 2       y  0_1_0  0.17312809 0.1337448 -0.11872562 0.3357634      30
#> 3       y  0_1_1  0.28734511 0.1415280 -0.03277037 0.4531697      30
#> 4       y  1_0_0 -0.45164688 0.2398978 -0.23899020 0.6315148      30
#> 5       y  1_0_1  0.60351100 0.2244373  0.11848720 0.9910574      30
#> 6       y  1_1_0  0.59793182 0.1885082  0.10502324 0.8928998      30
#> 7       y  1_1_1  0.68940619 0.1680313  0.39365385 0.9585453      30
#> 8       y     SA  0.88279964 0.2772250 -0.44086146 0.7079139      30
# }
```
