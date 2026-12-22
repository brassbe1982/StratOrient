# Getting started: strategy indices, configurations and dominance

StratOrient studies a firm’s *strategic orientation* as a configuration
of binary practices, and relates the configurations to firm performance.
This vignette defines an index, builds its configurations, chooses an
estimation design and compares the configurations descriptively. The
data are `wbes_example`, a simulated extract with the layout of the
World Bank Enterprise Surveys (WBES) Standardized Dataset; no survey
microdata ship with the package.

``` r

library(StratOrient)
```

## 1. Define an index

An index has K binary components. Here, financial-access strategy (FIN):
an account, an overdraft facility and a bank loan or line of credit. The
loan item `k8` keeps its raw WBES coding (1 = yes, 2 = no);
[`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)
recodes it.

``` r

fin <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                         LOAN = "k8"))
fin
#> <so_index> FIN: 3 components, 8 configurations
#>   Components (bit order):
#>     1. ACC      <- ChecAndORSavAccOwnshp
#>     2. OVD      <- OverDraftFacility
#>     3. LOAN     <- k8
so_configurations(3)
#> [1] "0_0_0" "0_0_1" "0_1_0" "0_1_1" "1_0_0" "1_0_1" "1_1_0" "1_1_1"
```

Each firm belongs to one of the 2^K configurations, written
`"ACC_OVD_LOAN"` in 0/1 form, so `"1_0_1"` is an account and a loan
without an overdraft.

``` r

d <- so_build(wbes_outcomes(wbes_example), fin)
table(d$FIN, useNA = "ifany")
#> 
#> 0_0_0 0_0_1 0_1_0 0_1_1 1_0_0 1_0_1 1_1_0 1_1_1 
#>   187    37    59    25   818   379   520   375
```

A firm with any component missing, or an item that its survey did not
ask, has no configuration (`NA`); see
[`vignette("wbes-workflow")`](https://brassbe1982.github.io/StratOrient/articles/wbes-workflow.md).

## 2. Audit the cells and choose a design

Effects are estimated against a baseline configuration. When almost
every firm has one component (for example an account), the standard
baseline `0_0_0` is too small, and an alternative baseline is better;
when adoption is rare, the rare-adoption design pools sparse cells.
[`so_cells()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
counts the firms in every cell, and
[`so_choose_design()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
applies the package’s design rules.

``` r

cells <- so_cells(d, fin, by = "wb_region", small = 30)
head(cells)
#>   group configuration      label   n      share     wshare small
#> 1  Full         0_0_0       None 187 0.07791667 0.07791667 FALSE
#> 2  Full         0_0_1  LOAN only  37 0.01541667 0.01541667 FALSE
#> 3  Full         0_1_0   OVD only  59 0.02458333 0.02458333 FALSE
#> 4  Full         0_1_1 OVD + LOAN  25 0.01041667 0.01041667  TRUE
#> 5  Full         1_0_0   ACC only 818 0.34083333 0.34083333 FALSE
#> 6  Full         1_0_1 ACC + LOAN 379 0.15791667 0.15791667 FALSE
so_choose_design(cells, fin)
#> <so_design> alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#>   Component ACC is held by 87.2% of firms; the no-component cell is
#>   small (< 30) in: EAP, MNA. Compare firms with ACC (baseline 1_0_0);
#>   keep the 0_0_0 tables for comparability.
```

Designs and contrasts can also be set by hand. The superadditivity
contrast `tau_111 - tau_100 - tau_010 - tau_001` tests whether the three
components are complements:

``` r

so_design("alternative_baseline", baseline = "0_0_0", K = 3,
          interaction = list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1")))
#> <so_design> alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
so_contrast_superadditivity(3)
#> <so_contrast> tau(1_1_1) - tau(1_0_0) - tau(0_1_0) - tau(0_0_1)  [vs 0_0_0]
#>   superadditivity: full configuration minus the sum of single components
```

## 3. Compare configurations: weighted means and dominance

[`so_wmeans()`](https://brassbe1982.github.io/StratOrient/reference/so_wmeans.md)
gives survey-weighted means of the outcomes by configuration, with
Kish-adjusted standard errors. The dominance layer then ranks
configurations across several outcomes at once.

``` r

outs <- c("lnSales_usd", "sales_growth", "emp_growth")
wm <- so_wmeans(d, fin, outs, weights = "wt_rs", small = 30)
wm[, 1:6]
#>     FIN   n lnSales_usd_mean lnSales_usd_se sales_growth_mean sales_growth_se
#> 1 0_0_0 187         12.65977     0.09742580     -0.0007734598     0.012319377
#> 2 0_0_1  37         13.22688     0.27872015     -0.0303399029     0.031818848
#> 3 0_1_0  59         13.55668     0.26855024      0.0082324395     0.021203169
#> 4 0_1_1  25         14.64589     0.36240388      0.0200194558     0.030297058
#> 5 1_0_0 818         13.26602     0.05738595      0.0164616778     0.005870197
#> 6 1_0_1 379         14.04717     0.09931803      0.0318086509     0.007902396
#> 7 1_1_0 520         14.04060     0.08269468      0.0417171438     0.007165037
#> 8 1_1_1 375         15.00024     0.11102070      0.0561582137     0.008595760
dom <- so_dominance(wm)
so_mds(dom)
#>     1_1_1     1_0_1     1_1_0     0_1_0     0_1_1     1_0_0     0_0_0     0_0_1 
#> 0.8095238 0.7619048 0.6666667 0.5714286 0.4761905 0.4761905 0.1428571 0.0952381
so_pareto(wm)$frontier
#> [1] "0_1_0" "1_0_1" "1_1_0" "1_1_1"
so_cei(wm)$CEI
#>      0_1_0      1_0_1      1_1_1      1_1_0      1_0_0      0_1_1      0_0_0 
#> 0.76919391 0.55371855 0.55071455 0.48326832 0.39368453 0.24313750 0.23514870 
#>      0_0_1 
#> 0.08330519
```

[`so_mds()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
gives the multidimensional dominance score (the share of pairwise
outcome comparisons a configuration wins),
[`so_pareto()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
the configurations that no other configuration beats on every outcome,
and
[`so_cei()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
an entropy- weighted composite.
[`so_pca()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
and
[`so_network()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
give the principal-component composite and dominance-network centrality.
[`so_dominance_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance_tables.md)
builds all of them for several samples at once.

## 4. Scores and typologies

For a continuous measure of strategic intensity,
[`so_score()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
returns a count, share, normalised, entropy or principal-component
score, and
[`so_typology()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
groups firms by their profile.

``` r

tech <- so_index("TECH", c(RND = "RnDSpendgly", FLT = "ForgLicenTechUse",
                           TRN = "formTraining"))
summary(so_score(wbes_example, tech, "entropy"))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#> 0.00000 0.00000 0.07361 0.18347 0.41101 1.00000
```

## Next steps

- [`vignette("wbes-workflow")`](https://brassbe1982.github.io/StratOrient/articles/wbes-workflow.md):
  preparing the WBES Standardized Dataset.
- [`vignette("causal-effects")`](https://brassbe1982.github.io/StratOrient/articles/causal-effects.md):
  doubly robust and double machine learning effects of configurations,
  complementarity tests, sensitivity analysis and report tables.
- [`vignette("replication")`](https://brassbe1982.github.io/StratOrient/articles/replication.md):
  replicating the eight ECA-MENA strategy-index studies.

The framework builds on Niankara (2024), *Journal of Open Innovation:
Technology, Market, and Complexity* 10(3), 100354,
<https://doi.org/10.1016/j.joitmc.2024.100354>. Run
`citation("StratOrient")` for the full references.
