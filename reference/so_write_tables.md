# Write and compare result tables

`so_write_tables()` writes the tables of an
[`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md)
result as CSV files with the file and column names of the WBES
strategy-index series, so that existing manuscript builders can read
them. `so_compare_tables()` compares two folders of such tables (for
example a new run against a reference run), matching rows on their text
columns and comparing the shared numeric columns.

## Usage

``` r
so_write_tables(res, dir)

so_compare_tables(dir_new, dir_ref, files = NULL, tol = 1e-08, rename = NULL)
```

## Arguments

- res:

  An
  [`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md)
  result.

- dir:

  Output folder (created if needed).

- dir_new, dir_ref:

  Folders with the new and the reference tables.

- files:

  File names to compare. Default: the CSV files present in both. A named
  vector compares files with different names: names are files in
  `dir_new`, values files in `dir_ref`. Significance-star columns
  (`sig*`) are never used to match rows.

- tol:

  Tolerance on absolute differences. Default `1e-8`.

- rename:

  Optional named character vector: column names in `dir_ref` mapped to
  the names used in `dir_new` (for example `c(ATE_111 = "ATE_joint")`).

## Value

`so_write_tables()`: the written file paths, invisibly.

`so_compare_tables()`: data frame with one row per file: rows compared,
rows unmatched, numeric columns compared, maximum absolute difference,
column with that difference, `missing_values` (values the new table
lacks; a failure), `extra_values` (values the reference did not report;
not a failure), and `status` (`PASS`, `FAIL` or `MISSING`).

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN), ]; d$w <- d$wt_rs
res <- so_pipeline(list(Full = d), spec, c("lnSales_usd", "sales_growth"),
                   alt_weights = NULL, causal = FALSE)
out <- file.path(tempdir(), "fin_tables")
so_write_tables(res, out)
so_compare_tables(out, out)[, c("file", "rows", "status")]
#>                              file rows status
#> 1              tab02_adoption.csv    8   PASS
#> 2   tab03_weighted_means_full.csv    8   PASS
#> 3                   tab04_mds.csv    8   PASS
#> 4     tab05_composite_indices.csv    8   PASS
#> 5    tab05b_composite_weights.csv    2   PASS
#> 6    tab06_network_centrality.csv    8   PASS
#> 7  tab06b_network_sensitivity.csv    8   PASS
#> 8       tab13_pareto_frontier.csv    1   PASS
#> 9   tabA1_pairwise_sales_diff.csv    8   PASS
#> 10       tabA2_wins_breakdown.csv    8   PASS
#> 11         tabA3_correlations.csv    5   PASS
```
