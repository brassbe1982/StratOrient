# Derived variables of the treated Standardized Dataset (ComprehData5)

The derived columns created by the data-treatment script
`WBESData_Script2.R` and the raw items each one uses.
[`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
uses it to mask a derived column whenever one of its source items was
not asked.

## Usage

``` r
wbes_derived
```

## Format

A data frame with columns `name` (derived column), `items` (raw items,
separated by `+`) and `rule` (how it is computed).

## Source

`WBESData_Script2.R` (28 July 2026 treatment).
