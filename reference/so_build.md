# Build the configuration variable of an orientation index

Creates the configuration factor (levels in standard order) and, for
`source = "code_digits"`, the component columns. Components coded 0/1
are used as they are; WBES yes/no items coded 1/2 are recoded to 1/0;
any other value (for example negative "don't know" codes) gives `NA`.

## Usage

``` r
so_build(data, spec, check = TRUE, require_asked = TRUE)
```

## Arguments

- data:

  A data frame.

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- check:

  Check consistency with a stored code (`code_col`) and with
  `check_cols`. Default `TRUE`; a mismatch is an error.

- require_asked:

  For WBES Standardized Dataset items: set the index to `NA` in surveys
  where a component was not asked (see
  [`wbes_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)).
  Needs `iso3` and `year`; components that are not WBES items are
  ignored. Default `TRUE`.

## Value

`data` with the configuration column `spec$name` (a factor) and the
attribute `"so_build"` (number of firms coded, consistency checks).

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_example, spec)
table(d$FIN, useNA = "ifany")
#> 
#> 0_0_0 0_0_1 0_1_0 0_1_1 1_0_0 1_0_1 1_1_0 1_1_1 
#>   187    37    59    25   818   379   520   375 
```
