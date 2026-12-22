# Convert WBES monetary items to US dollars

WBES monetary items (sales `d2`, sales three years ago `n3`, costs
`n2*`, investment `n5*`) are recorded in local currency. The harmonised
dataset harmonises definitions, not currencies, so levels must never be
pooled across economies before conversion. `wbes_to_usd()` divides each
value by the official exchange rate (local currency per US dollar, WDI
`PA.NUS.FCRF`) of the fiscal year it refers to, applies the survey-level
corrections in
[fx_survey_adjust](https://brassbe1982.github.io/StratOrient/reference/fx_survey_adjust.md)
(redenominations, surveys recorded in US dollars, unresolved units), and
optionally expresses the result in constant US dollars.

## Usage

``` r
wbes_to_usd(
  data,
  vars = NULL,
  lag = NULL,
  fx = StratOrient::fx_wdi,
  fx_extra = NULL,
  adjust = StratOrient::fx_survey_adjust,
  deflate = TRUE,
  base_year = 2015,
  suffix = "_usd",
  on_missing = c("stop", "na"),
  fiscal_year = c("survey", "firm"),
  fy_col = "a20y",
  hypotheses = FALSE
)
```

## Arguments

- data:

  A data frame with `iso3` and `year` (see
  [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md)).

- vars:

  Monetary columns to convert. Default: every recognised monetary column
  present (raw codes such as `"d2"` or `ComprehData5` names such as
  `"Sales"`).

- lag:

  Named integer vector: years before the reference fiscal year that each
  variable refers to. Default 3 for `n3`/`Sales3` and 0 otherwise.

- fx:

  Exchange-rate table with columns `iso3`, `year`, `fx`. Default
  [fx_wdi](https://brassbe1982.github.io/StratOrient/reference/fx_wdi.md).

- fx_extra:

  Optional data frame (`iso3`, `year`, `fx`) of rates that override or
  complete `fx` (for example rates missing from WDI).

- adjust:

  Survey corrections; default
  [fx_survey_adjust](https://brassbe1982.github.io/StratOrient/reference/fx_survey_adjust.md).
  Use `NULL` to switch them off.

- deflate:

  Logical; express values in constant US dollars of `base_year` with the
  US GDP deflator
  ([us_deflator](https://brassbe1982.github.io/StratOrient/reference/us_deflator.md)).
  Default `TRUE`.

- base_year:

  Base year of constant dollars. Default 2015.

- suffix:

  Suffix of the new columns. Default `"_usd"`.

- on_missing:

  What to do when a rate is missing: `"stop"` (default) or `"na"` (set
  to `NA` with a warning).

- fiscal_year:

  `"survey"` (default): the reference fiscal year is the survey year
  minus 1 for every firm, as in the legacy studies. `"firm"`: use each
  firm's close year of its last completed fiscal year (`fy_col`, WBES
  item `a20y`) where it was asked in the survey and lies within two
  years before the survey year; otherwise, or when no rate exists for
  that year, fall back to the survey year minus 1.

- fy_col:

  Column with the firm's fiscal-year close year. Default `"a20y"`.

- hypotheses:

  Apply the leading hypotheses recorded in `adjust`
  (`hypothesis_action`, `hypothesis_factor`) instead of the exclusions,
  for sensitivity analysis only. Default `FALSE`.

## Value

`data` with one new column per variable and the attribute `"fx_log"`
(one row per survey and variable: fiscal year, rate, correction applied,
and with `fiscal_year = "firm"` the share of firms using their own
fiscal year).

## Details

By default the reference fiscal year is the survey year minus 1 (the
last complete fiscal year), as in the Enterprise Surveys productivity
methodology (Francis et al., 2020). In the Standardized Dataset 70% of
firms with a valid `a20y` closed their fiscal year in the survey year
minus 1 and 23% in the survey year, which `fiscal_year = "firm"` takes
into account. Exclusions in `adjust` set the converted values to `NA`.

## Examples

``` r
d <- wbes_to_usd(wbes_example, vars = c("Sales", "Sales3"))
summary(log(d$Sales_usd))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   10.26   13.15   14.24   14.44   15.61   19.92 
head(attr(d, "fx_log"))
#>     survey variable fiscal_year         fx divide_by recorded_usd excluded
#> 1 KEN_2013    Sales        2012  84.529602         1        FALSE    FALSE
#> 2 KEN_2018    Sales        2017 103.410005         1        FALSE    FALSE
#> 3 IND_2014    Sales        2013  58.597845         1        FALSE    FALSE
#> 4 IND_2022    Sales        2021  73.918013         1        FALSE    FALSE
#> 5 BRA_2009    Sales        2008   1.833767         1        FALSE    FALSE
#> 6 TUR_2019    Sales        2018   4.828370         1        FALSE    FALSE
#>   share_own_fy
#> 1            0
#> 2            0
#> 3            0
#> 4            0
#> 5            0
#> 6            0
```
