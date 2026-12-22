# Multidimensional dominance analysis of configurations

Compares configurations on their weighted mean outcomes.
`so_dominance()` builds, for each outcome, the pairwise dominance matrix
(`D[i, j] = 1` when configuration `i` has a higher mean than `j`) with
absolute and percentage differences. From it:

- `so_mds()`: multidimensional dominance score, the share of pairwise
  wins over all outcomes,
  `MDS_s = sum_k sum_{j != s} D_sj / (K (N - 1))`;

- `so_wins()`: wins by outcome, total and MDS (Table A2 of the series);

- `so_pareto()`: configurations not Pareto-dominated (no other
  configuration is at least as good on every outcome and better on one);

- `so_cei()`: entropy-weighted composite index (outcome columns shifted
  to be positive, entropy weights `(1 - E_k) / sum (1 - E_k)`, min-max
  normalised outcomes);

- `so_pca()`: first principal component of the outcome means
  standardised with the population SD, signed so that the loading of
  `sign_outcome` is positive;

- `so_network()`: directed dominance graph (edge `i -> j` when `i` beats
  `j` on at least `threshold` outcomes) with out-degree, in-degree and
  eigenvector centrality; `so_network_sensitivity()` repeats it for
  several thresholds.

## Usage

``` r
so_dominance(wm, outcomes = attr(wm, "outcomes"), exclude = NULL)

so_mds(dom)

so_wins(dom)

so_pareto(wm, outcomes = attr(wm, "outcomes"), exclude = NULL)

so_cei(wm, outcomes = attr(wm, "outcomes"), exclude = NULL)

so_pca(
  wm,
  outcomes = attr(wm, "outcomes"),
  exclude = NULL,
  sign_outcome = outcomes[1]
)

so_network(dom, threshold = 2L)

so_network_sensitivity(dom, thresholds = 1:3)
```

## Arguments

- wm:

  Output of
  [`so_wmeans()`](https://brassbe1982.github.io/StratOrient/reference/so_wmeans.md)
  (or a data frame with the index column and `<outcome>_mean` columns,
  with `spec` given).

- outcomes:

  Outcomes to use. Default: those of `wm`.

- exclude:

  Configurations to leave out (for example small cells). Default none,
  as in the original studies' tables, which flag small cells instead.

- dom:

  Output of `so_dominance()`.

- sign_outcome:

  Outcome whose PC1 loading is made positive. Default: the first
  outcome.

- threshold:

  Minimum number of outcomes on which `i` must beat `j` for an edge
  `i -> j`. Default 2.

- thresholds:

  Thresholds for `so_network_sensitivity()`. Default `1:3`.

## Value

`so_dominance()`: an object of class `"so_dominance"`, a list with one
element per outcome (`D`, `Delta`, `DeltaPct`, `vals`).

`so_mds()`: named numeric vector, sorted in decreasing order.

`so_wins()`: data frame (index column, wins per outcome, `Total`,
`MDS`), sorted by decreasing MDS.

`so_pareto()`: list with `frontier` and `dominated` (configuration
codes, in standard order for the frontier).

`so_cei()`: list with `CEI` (sorted), `weights`, `entropy`, `Y_raw`,
`Y_norm`.

`so_pca()`: list with `PC1` (sorted scores), `loadings`, `EVR`
(explained variance ratios).

`so_network()`: list with `win_counts` (matrix), `edges` (data frame
`from`, `to`, `weight`) and `centrality` (index column, `out_degree`,
`in_degree`, `eigenvector`). Eigenvector centrality needs 'igraph'
(directed, weighted by win counts, scaled to a maximum of 1, as in the
series; `NA` without 'igraph', and 0 when igraph cannot compute it).

`so_network_sensitivity()`: data frame with out- and in-degree per
threshold (columns `out_degree_>=k`, `in_degree_>=k`).

## References

Pareto efficiency, entropy weighting and dominance networks as used in
the WBES strategy-index series (see
[`so_legacy_indices()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md)).

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
wm <- so_wmeans(d, spec, c("lnSales_usd", "sales_growth", "emp_growth"),
                weights = "wt_rs", small = 30)
dom <- so_dominance(wm)
so_mds(dom)
#>     1_1_1     1_0_1     1_1_0     0_1_0     0_1_1     1_0_0     0_0_0     0_0_1 
#> 0.8095238 0.7619048 0.6666667 0.5714286 0.4761905 0.4761905 0.1428571 0.0952381 
so_wins(dom)
#>     FIN lnSales_usd sales_growth emp_growth Total       MDS
#> 1 1_1_1           7            7          3    17 0.8095238
#> 2 1_0_1           5            5          6    16 0.7619048
#> 3 1_1_0           4            6          4    14 0.6666667
#> 4 0_1_0           3            2          7    12 0.5714286
#> 5 0_1_1           6            4          0    10 0.4761905
#> 6 1_0_0           2            3          5    10 0.4761905
#> 7 0_0_0           0            1          2     3 0.1428571
#> 8 0_0_1           1            0          1     2 0.0952381
so_pareto(wm)$frontier
#> [1] "0_1_0" "1_0_1" "1_1_0" "1_1_1"
so_cei(wm)$CEI
#>      0_1_0      1_0_1      1_1_1      1_1_0      1_0_0      0_1_1      0_0_0 
#> 0.76919391 0.55371855 0.55071455 0.48326832 0.39368453 0.24313750 0.23514870 
#>      0_0_1 
#> 0.08330519 
so_pca(wm, sign_outcome = "lnSales_usd")$PC1
#>      1_1_1      0_1_1      1_1_0      1_0_1      1_0_0      0_1_0      0_0_0 
#>  2.2599423  1.0095482  0.9238637  0.5676492 -0.5549147 -0.8074235 -1.5676910 
#>      0_0_1 
#> -1.8309743 
so_network(dom)$centrality
#>     FIN out_degree in_degree eigenvector
#> 1 0_0_0          1         6           0
#> 2 0_0_1          0         7           1
#> 3 0_1_0          3         4           0
#> 4 0_1_1          4         3           0
#> 5 1_0_0          2         5           0
#> 6 1_0_1          6         1           0
#> 7 1_1_0          5         2           0
#> 8 1_1_1          7         0           0
```
