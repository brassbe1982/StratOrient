# Real sales growth of WBES firms

Annualised growth between sales three fiscal years ago (`n3`) and sales
in the last fiscal year (`d2`). Both are in the same local currency
unit, so the ratio is unit-free; with `real = TRUE` it is deflated with
the economy's GDP deflator (WDI `NY.GDP.DEFL.ZS`), which matters in
high-inflation economies.

## Usage

``` r
wbes_sales_growth(
  data,
  sales = NULL,
  sales3 = NULL,
  years = 3,
  type = c("log", "rate", "symmetric"),
  real = TRUE,
  fx = StratOrient::fx_wdi,
  adjust = StratOrient::fx_survey_adjust
)
```

## Arguments

- data:

  A data frame with `iso3` and `year`.

- sales, sales3:

  Column names of current sales and sales three years ago. Defaults pick
  `Sales`/`d2` and `Sales3`/`n3`.

- years:

  Years between the two sales figures. Default 3.

- type:

  `"log"` (default, annualised log growth), `"rate"` (annualised
  compound rate) or `"symmetric"` (DHS growth
  `(d2 - n3) / ((d2 + n3) / 2)`, not annualised).

- real:

  Logical; deflate with the local GDP deflator. Default `TRUE`.

- fx:

  Table with `iso3`, `year`, `gdp_deflator`. Default
  [fx_wdi](https://brassbe1982.github.io/StratOrient/reference/fx_wdi.md).

- adjust:

  Survey corrections; default
  [fx_survey_adjust](https://brassbe1982.github.io/StratOrient/reference/fx_survey_adjust.md).

## Value

Numeric vector of growth rates (proportions), `NA` where sales are
missing or not positive, a deflator is missing, or the survey is
excluded.

## Examples

``` r
g <- wbes_sales_growth(wbes_example)
summary(g)
#>     Min.  1st Qu.   Median     Mean  3rd Qu.     Max. 
#> -0.43211 -0.05151  0.03441  0.03292  0.11777  0.42617 
```
