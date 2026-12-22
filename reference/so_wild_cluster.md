# Few-cluster inference for configuration effects: wild cluster bootstrap

With few clusters (for example surveys, or countries), the
cluster-robust standard error `SE_cluster`
([`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md))
is biased down and normal critical values over-reject (MacKinnon,
Nielsen and Webb, 2023). `so_wild_cluster()` adds, for every arm and
every contrast of a clustered
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
or
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
fit, three few-cluster alternatives computed from the firm-level
influence values the fit stores (no model is re-estimated):

- `p_t`: the CR1 standard error `SE_cluster sqrt(G / (G - 1))` with
  `t(G - 1)` critical values;

- `p_wild`: the restricted wild cluster bootstrap-t (null imposed) on
  the cluster sums of the influence values (a score bootstrap, Kline and
  Santos, 2012), with Webb six-point weights by default (Rademacher
  draws are enumerated when `2^G <= B`);

- `lower_wild`, `upper_wild`: the unrestricted wild bootstrap-t interval
  (symmetric percentile-t).

## Usage

``` r
so_wild_cluster(
  fit,
  contrasts = NULL,
  arms = TRUE,
  outcomes = fit$outcomes,
  null = 0,
  wild = TRUE,
  B = 999L,
  type = c("webb", "rademacher", "mammen"),
  seed = 1L,
  level = 0.95
)
```

## Arguments

- fit:

  An
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  or
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  result with clusters (argument `cluster`, or
  [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md)).

- contrasts:

  Optional named list of
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  objects.

- arms:

  Report every arm as well? Default `TRUE`.

- outcomes:

  Outcomes. Default: all outcomes of `fit`.

- null:

  Value under the null hypothesis: one number, or a named vector with
  one value per target (arm or contrast name; targets not named use 0).
  Default 0.

- wild:

  Run the wild bootstrap? Default `TRUE`; `FALSE` reports only the
  analytic columns.

- B:

  Bootstrap draws. Default 999.

- type:

  Auxiliary weights: `"webb"` (default), `"rademacher"` or `"mammen"`.

- seed:

  Seed of the draws (`NULL` leaves the generator untouched). Default 1.

- level:

  Confidence level of the interval. Default 0.95.

## Value

Data frame with `outcome`, `target` (arm or contrast name), `estimate`,
`SE_cluster`, `G` (clusters), `z`, `p_normal`, `SE_CR1`, `p_t`,
`top_share` and, with `wild`, `p_wild`, `lower_wild`, `upper_wild`,
`B_wild` (draws used).

## Details

The null is imposed by shifting the cluster scores in proportion to the
clusters' share of the (contrast-weighted) survey weight. `top_share`,
the largest cluster's share of the squared cluster scores, flags
degenerate clustered standard errors: when one cluster carries most of
the variance (for example after heavy trimming of a rare configuration),
no cluster-based inference is reliable.

## References

MacKinnon, J. G., Nielsen, M. O. and Webb, M. D. (2023). Cluster-robust
inference: a guide to empirical practice. *Journal of Econometrics*,
232(2), 272-299.
[doi:10.1016/j.jeconom.2022.04.001](https://doi.org/10.1016/j.jeconom.2022.04.001)

Kline, P. and Santos, A. (2012). A score based approach to wild
bootstrap inference. *Journal of Econometric Methods*, 1(1), 23-41.
[doi:10.1515/2156-6674.1006](https://doi.org/10.1515/2156-6674.1006)

## Examples

``` r
s <- so_sim(n = 2000, seed = 4, n_survey = 12, tau_sd = 0.5)
spec <- attr(s, "spec")
dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), cluster = "survey")
so_wild_cluster(dr, list(SA = so_contrast_superadditivity(3)), arms = FALSE, B = 199)
#>   outcome target  estimate SE_cluster  G        z     p_normal    SE_CR1
#> 1       y     SA 0.5106631  0.1431491 12 3.567352 0.0003606068 0.1495143
#>           p_t top_share      p_wild lower_wild upper_wild B_wild
#> 1 0.005769118 0.2807879 0.005025126  0.1016453   0.919681    199
```
