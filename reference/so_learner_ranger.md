# Nuisance learners for configuration effects

`so_learner_ranger()` uses random forests from 'ranger' for outcome
regressions and treatment probabilities (the default of
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md),
with the settings of the WBES strategy-index series). `so_learner_lm()`
uses linear regression and logistic regression and needs no extra
package.

## Usage

``` r
so_learner_ranger(
  num.trees = 100L,
  max.depth = 4L,
  min.node.size = 5L,
  seed = 42L,
  num.threads = 1L,
  mtry = NULL
)

so_learner_lm()

so_learner_stack(
  learners = list(so_learner_lm(), so_learner_ranger(num.trees = 300L, max.depth = 0L)),
  folds = 3L,
  step = 0.05,
  seed_inner = 1L
)
```

## Arguments

- num.trees, max.depth, min.node.size, seed, num.threads:

  Passed to
  [`ranger::ranger()`](http://imbs-hl.github.io/ranger/reference/ranger.md).
  Defaults 100, 4, 5, 42 and 1 (single-threaded, so that results are
  reproducible). `max.depth = 0` grows unrestricted trees.

- mtry:

  Number of covariate columns considered at each split. `NULL` (default)
  keeps the 'ranger' default, the rounded-down square root of the number
  of columns, so that earlier results are unchanged. A positive integer
  (capped at the number of columns) or a function of the number of
  columns, for example `function(p) max(1, floor(p / 3))`. With many
  dummy columns (sector, country, year) the default considers few
  substantive covariates per split, and forests under-fit; a larger
  `mtry` is then advisable, notably for joint AIPW where propensities
  are clipped.

- learners:

  For `so_learner_stack()`: a list of learners to combine. Default:
  linear/logistic regression and a random forest with 300 unrestricted
  trees.

- folds:

  Inner cross-validation folds for the stacking weights. Default 3.

- step:

  Grid step of the stacking weights on the simplex. Default 0.05.

- seed_inner:

  Seed of the inner folds. Default 1.

## Value

An object of class `"so_learner"`.

## Details

`so_learner_stack()` combines several learners with convex weights
chosen by inner cross-validation on each training fold: mean squared
error for outcome models, Brier score for propensity scores. It is
slower (the base learners are fitted `folds + 1` times) but protects
against choosing a learner whose bias the Monte Carlo study shows (for
example shallow forests under smooth confounding, or linear models under
nonlinear confounding).

## Examples

``` r
so_learner_lm()
#> <so_learner> lm
so_learner_ranger(mtry = function(p) max(1, floor(p / 3)))
#> <so_learner> ranger (100 trees, max depth 4, min node 5, mtry function, seed 42)
```
