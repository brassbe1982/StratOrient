# Cluster-robust (survey-clustered) standard errors for configuration effects

Adds cluster-robust standard errors to an effect fit from
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
or
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md),
computed from the firm-level influence values the fit already stores, so
no model is re-estimated. With clusters `g` (for example the survey,
i.e. economy and year, of each firm),
`SE_cluster = sqrt(sum_g (sum_{i in g} W_i psi_i)^2) / n`, the
linearisation variance of the weighted moment with the firm terms summed
within clusters. When every firm is its own cluster it equals
`SE_design`.

## Usage

``` r
so_cluster_se(fit, data, cluster = "survey", id = "firm_id")
```

## Arguments

- fit:

  An
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  or
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  result.

- data:

  The data the fit was estimated on (or any data frame with the same
  firm identifiers), containing `id` and `cluster`.

- cluster:

  Cluster column. Default `"survey"`.

- id:

  Firm identifier column, as used in the fit. Default `"firm_id"`.

## Value

`fit`, with a `SE_cluster` column added to `results`, the element
`cluster` (named character vector: cluster of each firm in the fit) and
`settings$cluster`.

## Details

Firms in the same survey share the sampling frame, the fieldwork and
economy-wide shocks, so their influence values are correlated and
`SE_design`, which treats firms as independent, understates the
uncertainty. In the Standardized-Dataset application (231,270 firms in
407 surveys) a survey-cluster bootstrap gave standard errors 1.16 to
1.79 times `SE_design`, and `SE_cluster` was within 0.83 to 1.14 of the
bootstrap.

The fit keeps the firm-to-cluster map (element `cluster`) and the
cluster column (`settings$cluster`), so
[`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
also reports `SE_cluster` for contrasts and
[`so_effects_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
uses it by default.

## See also

[`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
with `cluster` for the cluster bootstrap, which also re-estimates the
nuisance models.

## Examples

``` r
s <- so_sim(n = 2000, seed = 4)
spec <- attr(s, "spec")
dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
dr <- so_cluster_se(dr, s, cluster = "country")
dr$results[, c("config", "ATE", "SE_design", "SE_cluster")]
#>   config        ATE SE_design SE_cluster
#> 1  0_0_1 0.14213784 0.1267688 0.06722940
#> 2  0_1_0 0.02152626 0.1280341 0.09228678
#> 3  0_1_1 0.37791984 0.1417571 0.12540378
#> 4  1_0_0 0.38987628 0.1260204 0.06035906
#> 5  1_0_1 0.52868064 0.1356491 0.09373651
#> 6  1_1_0 0.39581728 0.1258621 0.07583069
#> 7  1_1_1 0.87484782 0.1160672 0.08782011
so_contrast_test(dr, so_contrast_superadditivity(3))[, c("Surplus", "SE_design", "SE_cluster")]
#>     Surplus SE_design SE_cluster
#> 1 0.3213074 0.2391163  0.1020504
```
