# Standard firm performance outcomes and controls

`wbes_outcomes()` builds the performance outcomes used by the package
from a WBES data frame (raw item codes or `ComprehData5` names);
`wbes_controls()` builds harmonised control variables. Items not asked
in a survey are masked first (see
[`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)),
so imputed answers never enter an outcome.

## Usage

``` r
wbes_outcomes(
  data,
  outcomes = NULL,
  mask = TRUE,
  winsor = NULL,
  base_year = 2015,
  fx_extra = NULL,
  on_missing = "na"
)

wbes_controls(data)
```

## Arguments

- data:

  A data frame with `iso3` and `year` (see
  [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md)).

- outcomes:

  Outcomes to build; default all of those available:

  - `lnSales_usd`: log sales, constant `base_year` US dollars;

  - `sales_growth`: annualised real log sales growth over 3 years;

  - `lnLabProd_usd`: log sales per permanent full-time employee
    (constant USD);

  - `emp_growth`: annualised log growth of permanent full-time
    employees;

  - `capacity_util`: capacity utilisation, percent (manufacturing; 0 is
    treated as missing because `ComprehData5` zero-fills `f1`);

  - `export_share`: direct exports, percent of sales;

  - `product_innov`, `process_innov`: new product/service or process in
    the last 3 years (0/1).

- mask:

  Mask items not asked in each survey first. Default `TRUE`.

- winsor:

  Optional quantile pair for winsorising the growth outcomes within the
  data, for example `c(0.01, 0.99)`. Default `NULL` (none).

- base_year, fx_extra:

  Passed to
  [`wbes_to_usd()`](https://brassbe1982.github.io/StratOrient/reference/wbes_to_usd.md).

- on_missing:

  Passed to
  [`wbes_to_usd()`](https://brassbe1982.github.io/StratOrient/reference/wbes_to_usd.md);
  default `"na"` so that surveys without an exchange rate get `NA`
  levels with a warning.

## Value

`data` with the outcome columns added (existing columns of the same name
are overwritten).

`wbes_controls()`: `data` with `firm_age`, `log_emp`, `female_owner`,
`manager_exp`, `sector`, `iso3` and `year` (those that can be built).

## Examples

``` r
d <- wbes_outcomes(wbes_example)
summary(d[, c("lnSales_usd", "sales_growth", "emp_growth")])
#>   lnSales_usd     sales_growth        emp_growth      
#>  Min.   :10.26   Min.   :-0.43211   Min.   :-0.26113  
#>  1st Qu.:13.15   1st Qu.:-0.05151   1st Qu.:-0.04451  
#>  Median :14.24   Median : 0.03441   Median : 0.00000  
#>  Mean   :14.44   Mean   : 0.03292   Mean   : 0.01526  
#>  3rd Qu.:15.61   3rd Qu.: 0.11777   3rd Qu.: 0.07438  
#>  Max.   :19.92   Max.   : 0.42617   Max.   : 0.30543  
d <- wbes_controls(d)
head(d[, c("firm_age", "log_emp", "female_owner", "manager_exp", "sector")])
#>   firm_age  log_emp female_owner manager_exp         sector
#> 1       19 1.945910            1          13  Manufacturing
#> 2       19 2.484907            1          25         Retail
#> 3        8 4.143135            0          16  Manufacturing
#> 4       10 3.258097            1          26 Other Services
#> 5        2 2.890372            0          20  Manufacturing
#> 6       20 1.386294            0          15 Other Services
```
