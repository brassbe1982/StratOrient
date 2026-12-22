# Joint copula model of three performance outcomes

Fits a trivariate copula regression of three continuous performance
outcomes (for example log sales, sales growth and employment growth) on
configuration dummies and controls, by full maximum likelihood with the
author's 'TriCopula' package, and reports the effect of each
configuration on each outcome together with the dependence between the
outcomes. With `dependence = "configuration"`, the correlations between
outcomes may differ across configurations (for example whether an
orientation changes the trade-off between growth and productivity).

## Usage

``` r
so_copula(
  data,
  spec,
  outcomes,
  controls,
  factors = NULL,
  arms = NULL,
  baseline = NULL,
  margins = "gaussian",
  copula = "gaussian",
  dependence = c("constant", "configuration"),
  weights = "w",
  ...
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

  Three continuous outcome columns.

- controls:

  Control columns (numeric).

- factors:

  Optional factor columns added as fixed effects (keep their number of
  levels moderate).

- arms, baseline:

  Configurations compared with the baseline. Defaults: all
  configurations present against the no-component configuration.

- margins:

  Marginal distributions, recycled to three (see
  `TriCopula::tricopula()`). Default `"gaussian"`.

- copula:

  `"gaussian"`, `"student"` or `"pcc"`. Default `"gaussian"`.

- dependence:

  `"constant"` (default) or `"configuration"` (the copula correlations
  depend on the configuration dummies).

- weights:

  Weight column, used as sampling weights (sandwich covariance). Default
  `"w"`; `NULL` for none.

- ...:

  Passed to `TriCopula::tricopula()`.

## Value

An object of class `"so_copula"`: `fit` (the 'TriCopula' fit), `effects`
(average effect of each arm versus the baseline on each outcome, with
standard error, confidence limits and p-value, from
`TriCopula::tc_effects()`), `dependence` (from
`TriCopula::tc_dependence()`), `rho_by_configuration` (mean pairwise
correlations by configuration when they vary), `formulas`, `n`.

## References

Niankara, I. (2024). Evaluating the influence of digital strategy on the
interplay between quality certification and sales performance using data
science and machine learning algorithms. *Journal of Open Innovation:
Technology, Market, and Complexity*, 10(3), 100354.
[doi:10.1016/j.joitmc.2024.100354](https://doi.org/10.1016/j.joitmc.2024.100354)

## Examples

``` r
# \donttest{
# TriCopula (GitHub): remotes::install_github("brassbe1982/TriCopula")
if (nzchar(system.file(package = "TriCopula"))) {
  spec <- so_catalogue_index("S-FIN")
  d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
  cp <- so_copula(d, spec, c("lnSales_usd", "sales_growth", "emp_growth"),
                  controls = c("firm_age", "log_emp"), arms = c("1_0_0", "1_1_1"))
  cp
}
# }
```
