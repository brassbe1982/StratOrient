# Define a strategic-orientation index

An orientation index combines `K` binary strategy components into `2^K`
mutually exclusive configurations, coded by their bits in component
order (for `K = 3`: `"0_0_0"`, `"0_0_1"`, ..., `"1_1_1"`; the first
component is the leftmost bit). `so_index()` stores the definition;
[`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)
creates the configuration variable in a data set.

## Usage

``` r
so_index(
  name,
  components,
  labels = NULL,
  source = c("columns", "code_digits"),
  code_col = name,
  check_cols = NULL,
  design = NULL,
  contrasts = NULL,
  contrast_outcomes = NULL,
  linked_outcomes = NULL,
  settings = list(),
  description = "",
  reference = ""
)
```

## Arguments

- name:

  Index name, also the name of the configuration column created by
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md),
  for example `"FIVI"`.

- components:

  Named character vector: short component names (used in labels and
  contrasts) mapped to data columns, in bit order, for example
  `c(CSAO = "ChecAndORSavAccOwnshp", OF = "OverDraftFacility")`.
  `K >= 2`.

- labels:

  Optional named character vector of configuration labels, named by
  configuration code. Default: built from the component names (`"None"`,
  `"CSAO only"`, `"CSAO + OF"`, ...).

- source:

  `"columns"` (default): components are columns of the data.
  `"code_digits"`: only the coded index (`code_col`) is in the data and
  the components are read from its digits.

- code_col:

  Column holding a pre-computed configuration code (`"1_0_1"`). With
  `source = "columns"`, it is checked against the components when
  present. Default `name`.

- check_cols:

  Optional named character vector: component short name mapped to a
  second column that must agree with it for every firm (for example
  `c(POLT = "WebOrAPP")` in SGPII).

- design:

  Optional original or chosen design, from
  [`so_design()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md).

- contrasts:

  Optional named list of contrasts, from
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md).

- contrast_outcomes:

  Outcomes on which the contrasts are tested (default: all outcomes).

- linked_outcomes:

  Outcomes mechanically linked to the components (for example innovation
  when a component is R&D); reported but not used for rankings.

- settings:

  Optional list of analysis settings (outcomes, controls, weights,
  samples, ...), used by the legacy specifications.

- description, reference:

  Free text: what the index measures, and the source article.

## Value

An object of class `"so_index"`.

## Examples

``` r
fin <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                         LOAN = "loan"))
fin
#> <so_index> FIN: 3 components, 8 configurations
#>   Components (bit order):
#>     1. ACC      <- ChecAndORSavAccOwnshp
#>     2. OVD      <- OverDraftFacility
#>     3. LOAN     <- loan
so_configurations(3)
#> [1] "0_0_0" "0_0_1" "0_1_0" "0_1_1" "1_0_0" "1_0_1" "1_1_0" "1_1_1"
```
