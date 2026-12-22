# Prepare a WBES Standardized-Dataset analysis sample

One step from a treated file such as `ComprehData5` to an analysis
sample: survey identifiers
([`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md));
firm-level imputation undone with the raw file
([`wbes_mask_imputed()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_imputed.md))
or, without it, items not asked in a survey masked
([`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md));
raw items joined
([`wbes_join_raw()`](https://brassbe1982.github.io/StratOrient/reference/wbes_join_raw.md),
for example the credit item `k8` and the population weight `wt`);
standard outcomes
([`wbes_outcomes()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md))
and controls
([`wbes_controls()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md));
the catalogue component columns
([`so_catalogue_prepare()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md));
and the analysis weight `w` and cluster
([`wbes_design()`](https://brassbe1982.github.io/StratOrient/reference/wbes_design.md)).

## Usage

``` r
wbes_analysis_sample(
  data,
  raw = NULL,
  join = c("k8", "wt"),
  weights = "country_equal",
  winsor = c(0.01, 0.99),
  verbose = TRUE
)
```

## Arguments

- data:

  A treated WBES data frame (for example read with
  [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)).

- raw:

  Optional raw Standardized Dataset (data frame or path). Strongly
  recommended: without it, values imputed inside surveys that asked an
  item (refusals, "don't know") cannot be undone.

- join:

  Raw items to join. Default `c("k8", "wt")` (those present in `raw`).

- weights:

  Weighting scheme, see
  [`wbes_design()`](https://brassbe1982.github.io/StratOrient/reference/wbes_design.md).
  Default `"country_equal"`.

- winsor:

  Quantiles for winsorising growth outcomes. Default `c(0.01, 0.99)`.

- verbose:

  Print the masking summaries. Default `TRUE`.

## Value

The analysis data frame, with attribute `"preparation"` (masking and
join reports).

## Examples

``` r
a <- wbes_analysis_sample(wbes_example, verbose = FALSE)
summary(a[, c("lnSales_usd", "sales_growth", "w")])
#>   lnSales_usd     sales_growth            w           
#>  Min.   :10.26   Min.   :-0.26159   Min.   :0.004118  
#>  1st Qu.:13.15   1st Qu.:-0.05151   1st Qu.:0.348020  
#>  Median :14.24   Median : 0.03441   Median :0.715833  
#>  Mean   :14.44   Mean   : 0.03303   Mean   :1.000000  
#>  3rd Qu.:15.61   3rd Qu.: 0.11777   3rd Qu.:1.321447  
#>  Max.   :19.92   Max.   : 0.32099   Max.   :8.843688  
```
