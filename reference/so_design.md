# Causal designs and contrasts for orientation indices

`so_design()` records which configurations are compared: a primary panel
(baseline and arms) and, optionally, an interaction panel among firms
sharing a common component. `so_contrast()` records a linear contrast of
configuration effects. `so_contrast_superadditivity()` builds the
standard complementarity contrasts.

## Usage

``` r
so_design(
  type = c("standard", "alternative_baseline", "rare_adoption"),
  baseline = NULL,
  arms = NULL,
  interaction = NULL,
  K = NULL,
  rationale = ""
)

so_contrast(coef, baseline, label = "")

so_contrast_superadditivity(K, given = NULL)
```

## Arguments

- type:

  `"standard"`, `"alternative_baseline"` or `"rare_adoption"`.

- baseline:

  Baseline configuration of the primary panel.

- arms:

  Arms compared with the baseline (default: all other configurations).

- interaction:

  Optional list with `baseline` and `arms` of an interaction panel (for
  example firms holding an account in FIVI: baseline `"1_0_0"`, arms
  `"1_0_1"`, `"1_1_0"`, `"1_1_1"`).

- K:

  Number of components (needed when `arms` is not given).

- rationale:

  Free text.

- coef:

  Named numeric vector of contrast weights on configuration effects.

- label:

  Short description of the contrast.

- given:

  Optional index of a component held at 1: the contrast is then computed
  among firms with that component, relative to the configuration with
  only that component (the 2x2 interaction of FIVI, CO2MSI and GSVI for
  `K = 3`).

## Value

`so_design()`: an object of class `"so_design"`.

`so_contrast()`: an object of class `"so_contrast"`.

`so_contrast_superadditivity()`: an `so_contrast`. Without `given`:
effect of the full configuration minus the sum of the single-component
effects, relative to the no-component configuration
(`tau(1_1_1) - tau(1_0_0) - tau(0_1_0) - tau(0_0_1)` for `K = 3`). With
`given = 1` and `K = 3`: `tau(1_1_1) - tau(1_1_0) - tau(1_0_1)` relative
to `"1_0_0"`.

## Examples

``` r
so_design("alternative_baseline", baseline = "0_0_0", K = 3,
          interaction = list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1")))
#> <so_design> alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
so_contrast_superadditivity(3)
#> <so_contrast> tau(1_1_1) - tau(1_0_0) - tau(0_1_0) - tau(0_0_1)  [vs 0_0_0]
#>   superadditivity: full configuration minus the sum of single components
so_contrast_superadditivity(3, given = 1)
#> <so_contrast> tau(1_1_1) - tau(1_1_0) - tau(1_0_1)  [vs 1_0_0]
#>   interaction among firms with component 1: full configuration minus pairs with component 1
```
