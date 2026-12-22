# Summary tables of the dominance analysis

`so_dominance_tables()` runs the whole descriptive and dominance
analysis on one or more samples and returns the standard tables of the
WBES strategy-index series: weighted means (Table 3, Table 9), MDS by
sample (Table 4), composite indices (Table 5), network centrality and
its threshold sensitivity (Table 6), Pareto frontiers (Table 13),
pairwise log-sales differences (Table A1) and wins (Table A2).

## Usage

``` r
so_dominance_tables(
  samples,
  spec,
  outcomes,
  weights = "w",
  sign_outcome = outcomes[1],
  small = 100L
)
```

## Arguments

- samples:

  A named list of data frames, each with the configuration column (the
  first is the main sample, for example `"Full"`).

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- outcomes:

  Outcome columns.

- weights:

  Weight column. Default `"w"`.

- sign_outcome:

  Outcome whose PC1 loading is made positive. Default: the first
  outcome.

- small:

  Small-cell threshold. Default 100.

## Value

A list of data frames named `wmeans`, `wmeans_by_sample`, `mds`,
`composite`, `composite_weights`, `network`, `network_sensitivity`,
`pareto`, `pairwise_first_outcome` and `wins`, plus the objects `wm`,
`dom`, `cei` and `pca` by sample.

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
tabs <- so_dominance_tables(list(Full = d, AFR = d[d$wb_region == "AFR", ]), spec,
                            c("lnSales_usd", "sales_growth", "emp_growth"),
                            weights = "wt_rs", small = 30)
tabs$mds
#>     FIN            Label   Full    AFR
#> 1 1_1_1 ACC + OVD + LOAN 0.8095 0.7143
#> 2 1_0_1       ACC + LOAN 0.7619 0.6667
#> 3 1_1_0        ACC + OVD 0.6667 0.5714
#> 4 0_1_0         OVD only 0.5714 0.4762
#> 5 0_1_1       OVD + LOAN 0.4762 0.5714
#> 6 1_0_0         ACC only 0.4762 0.3333
#> 7 0_0_0             None 0.1429 0.3333
#> 8 0_0_1        LOAN only 0.0952 0.3333
tabs$composite
#>     FIN            Label Entropy_CEI PCA_PC1 Rank
#> 1 0_1_0         OVD only      0.7692 -0.8074    1
#> 2 1_0_1       ACC + LOAN      0.5537  0.5676    2
#> 3 1_1_1 ACC + OVD + LOAN      0.5507  2.2599    3
#> 4 1_1_0        ACC + OVD      0.4833  0.9239    4
#> 5 1_0_0         ACC only      0.3937 -0.5549    5
#> 6 0_1_1       OVD + LOAN      0.2431  1.0095    6
#> 7 0_0_0             None      0.2351 -1.5677    7
#> 8 0_0_1        LOAN only      0.0833 -1.8310    8
```
