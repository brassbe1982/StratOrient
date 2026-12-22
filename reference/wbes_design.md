# Survey weights and clusters for pooled WBES analyses

Adds an analysis weight `.w` and a cluster identifier `.cluster`.
Weighting schemes:

- `"country_equal"`: each survey (country-year) gets the same total
  weight; the firms within a survey are weighted by the survey's
  sampling weights. This is the scaling of `wt_rs` in the Standardized
  Dataset, whose weights sum to 1 within every survey.

- `"population"`: the original sampling weights (`wt`, the number of
  establishments each firm represents), so that larger economies weigh
  more. `wt` is not in `ComprehData5`; join it from the raw file by
  `idstd`.

- `"unweighted"`: every firm has weight 1.

- the name of any weight column, for example `"wmedian"` in the
  2019-2020 ECA-MENA extract.

## Usage

``` r
wbes_design(
  data,
  weights = "country_equal",
  cluster = "survey",
  normalise = TRUE
)
```

## Arguments

- data:

  A data frame with `iso3` and `year`.

- weights:

  Weighting scheme or weight column. Default `"country_equal"`.

- cluster:

  `"survey"` (default, country-year), `"country"`, `"none"` or a column
  name.

- normalise:

  Rescale `.w` to mean 1 over the rows of `data`. Default `TRUE`.

## Value

`data` with `.w` and `.cluster`, and the attribute `"design"`.

## Examples

``` r
d <- wbes_design(wbes_example)
tapply(d$.w, d$survey, sum)[1:3]
#> BRA_2009 COL_2023 EGY_2020 
#>      200      200      200 
```
