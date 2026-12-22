# Run the full orientation analysis for an index

One call that runs, on one or more samples, everything the WBES
strategy-index series reports: weighted means and the dominance
analysis, DR and DML configuration effects (primary panel, and the
interaction panel when the design has one), the index's contrasts,
regional heterogeneity, DR/DML agreement, E-values, and the dominance
rankings under alternative weights.
[`so_write_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
writes the results with the series' file names.

## Usage

``` r
so_pipeline(
  samples,
  spec,
  outcomes = spec$settings$outcomes,
  weights = "w",
  alt_weights = spec$settings$alt_weights,
  methods = c("dr", "dml"),
  binary = NULL,
  continuous = spec$settings$evalue_continuous,
  causal = TRUE,
  ...
)
```

## Arguments

- samples:

  Named list of data frames (the first is the main sample; the second
  and third, when present, are compared in the heterogeneity tests).
  Each needs the configuration column (see
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md))
  or the components.

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- outcomes:

  Outcome columns. Default `spec$settings$outcomes`.

- weights:

  Weight column. Default `"w"`.

- alt_weights:

  Alternative weight columns for the robustness of the dominance
  rankings. Default `spec$settings$alt_weights`.

- methods:

  Estimators, a subset of `c("dr", "dml")`.

- binary, continuous:

  Outcomes for the E-values. Defaults: the innovation outcomes
  `ProdServInnov` and `ProcessInnov` when present (binary) and
  `spec$settings$evalue_continuous` (continuous).

- causal:

  Run the causal estimators. Default `TRUE`; `FALSE` gives the
  descriptive and dominance results only (fast).

- ...:

  Passed to
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  (for example `learner`, `controls`).

## Value

An object of class `"so_results"`: a list with `dominance` (from
[`so_dominance_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance_tables.md)),
`cells`, `correlations`, `effects` (all
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
fits), `estimates` (their results stacked), `contrasts`,
`heterogeneity`, `interaction_heterogeneity`, `agreement`, `evalues`,
`alt_weights` and `spec`.

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"),
                 contrasts = list(`Three-way` = so_contrast_superadditivity(3)))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN), ]
d$w <- d$wt_rs
res <- so_pipeline(list(Full = d, AFR = d[d$wb_region == "AFR", ],
                        Other = d[d$wb_region != "AFR", ]), spec,
                   outcomes = c("lnSales_usd", "sales_growth"), alt_weights = NULL,
                   learner = so_learner_lm(), controls = c("nyearsOper", "l1", "femOwner"),
                   factors = c(country = "CNTname"), top = 12)
res
#> <so_results> FIN: samples Full, AFR, Other; outcomes lnSales_usd, sales_growth
#>   MDS ranking (Full): 1_1_1 > 0_1_1 > 1_0_1 ...
#>   84 configuration effects (DR, DML)
#>   contrasts: Three-way
#>   DR/DML sign agreement: 92.9%
head(res$estimates)
#>     panel Estimator sample   FIN     outcome       ATE         SE    tstat    n
#> 1 primary        DR   Full 0_0_1 lnSales_usd 0.1061625 0.37905851 0.280069  224
#> 2 primary        DR   Full 0_1_0 lnSales_usd 0.6606788 0.21165196 3.121534  246
#> 3 primary        DR   Full 0_1_1 lnSales_usd 0.9720611 0.36017168 2.698883  212
#> 4 primary        DR   Full 1_0_0 lnSales_usd 0.4167300 0.08395065 4.963987 1005
#> 5 primary        DR   Full 1_0_1 lnSales_usd 0.7955347 0.10417263 7.636696  566
#> 6 primary        DR   Full 1_1_0 lnSales_usd 0.9094459 0.10585757 8.591222  707
#>    SE_design    clipped
#> 1 0.40967305 0.14732143
#> 2 0.21133021 0.05691057
#> 3 0.30327480 0.61792453
#> 4 0.09414063 0.03681592
#> 5 0.12296504 0.09893993
#> 6 0.11743499 0.11881188
```
