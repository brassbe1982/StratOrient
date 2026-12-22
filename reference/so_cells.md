# Configuration cell counts and design choice

`so_cells()` counts firms (and weighted shares) in each configuration,
by group, and flags small cells. `so_choose_design()` recommends a
causal design from the cell counts, following the rules used in the WBES
strategy-index series:

- alternative baseline, when one component is near-universal or the
  no-component cell is small in some group: compare firms sharing the
  common component (baseline = that component alone);

- rare adoption, when three or more single or paired cells are small in
  the full sample: rank populated cells only and test interactions in
  the 2x2 panel of the most common component;

- standard otherwise (baseline = no component), with an optional
  interaction panel when most firms adopt nothing.

## Usage

``` r
so_cells(data, spec, by = NULL, weights = NULL, small = 100L)

so_choose_design(cells, spec, universal = 0.85, none_share = 0.7)
```

## Arguments

- data:

  A data frame with the configuration column (see
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)).

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- by:

  Optional grouping column (for example `"Region2"`); a `"Full"` row is
  always included.

- weights:

  Optional weight column for weighted shares.

- small:

  Small-cell threshold. Default 100.

- cells:

  Output of `so_cells()`.

- universal:

  Adoption share above which a component counts as near-universal.
  Default 0.85.

- none_share:

  Share of no-component firms above which an interaction panel is
  suggested in the standard design. Default 0.70.

## Value

`so_cells()`: a data frame with `group`, `configuration`, `label`, `n`,
`share`, `wshare` and `small`.

`so_choose_design()`: an
[`so_design()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
object with the rationale.

## Examples

``` r
spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_example, spec)
cells <- so_cells(d, spec, by = "wb_region", small = 30)
head(cells)
#>   group configuration      label   n      share     wshare small
#> 1  Full         0_0_0       None 187 0.07791667 0.07791667 FALSE
#> 2  Full         0_0_1  LOAN only  37 0.01541667 0.01541667 FALSE
#> 3  Full         0_1_0   OVD only  59 0.02458333 0.02458333 FALSE
#> 4  Full         0_1_1 OVD + LOAN  25 0.01041667 0.01041667  TRUE
#> 5  Full         1_0_0   ACC only 818 0.34083333 0.34083333 FALSE
#> 6  Full         1_0_1 ACC + LOAN 379 0.15791667 0.15791667 FALSE
so_choose_design(cells, spec)
#> <so_design> alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#>   Component ACC is held by 87.2% of firms; the no-component cell is
#>   small (< 30) in: EAP, MNA. Compare firms with ACC (baseline 1_0_0);
#>   keep the 0_0_0 tables for comparability.
```
