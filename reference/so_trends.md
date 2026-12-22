# Adoption of orientation configurations by group

Weighted and unweighted shares of each configuration by group (for
example by survey year, region or income group), for trends and
comparisons across waves.

## Usage

``` r
so_trends(data, spec, by = "year", weights = "w")
```

## Arguments

- data:

  A data frame with the configuration column.

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- by:

  Grouping column(s). Default `"year"`.

- weights:

  Weight column. Default `"w"`; `NULL` for unweighted shares only.

## Value

Long data frame: the grouping columns, `configuration`, `label`, `n`,
`share`, `wshare`, and the number of firms in the group.

## Examples

``` r
spec <- so_catalogue_index("S-FIN")
d <- so_build(wbes_analysis_sample(wbes_example, verbose = FALSE), spec)
head(so_trends(d, spec, by = "wb_region"))
#>   wb_region configuration      label   n       share      wshare firms
#> 1       AFR         0_0_0       None  47 0.078333333 0.101711091   600
#> 2       AFR         0_0_1  LOAN only   9 0.015000000 0.012229723   600
#> 3       AFR         0_1_0   OVD only  18 0.030000000 0.033559984   600
#> 4       AFR         0_1_1 OVD + LOAN   5 0.008333333 0.005319083   600
#> 5       AFR         1_0_0   ACC only 182 0.303333333 0.339069501   600
#> 6       AFR         1_0_1 ACC + LOAN 109 0.181666667 0.166475557   600
```
