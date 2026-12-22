# Simulate firm data with known configuration effects

Generates firms with `K` binary strategy components whose adoption
depends on observed covariates (confounding), and outcomes whose
configuration effects are known. Used for tests, examples and the Monte
Carlo study in `inst/montecarlo/`.

## Usage

``` r
so_sim(
  n = 3000L,
  K = 3L,
  main = c(0.3, 0.15, 0.1),
  complementarity = 0.2,
  alpha = 0,
  confounding = 0.8,
  rho = 1,
  sigma = 1,
  n_sector = 8L,
  n_country = 10L,
  weights = TRUE,
  nonlinear = FALSE,
  seed = NULL,
  n_survey = 0L,
  survey_sd = 0,
  tau_sd = 0,
  het = 0
)

so_truth(sim, population = c("pair", "all", "overlap"), clip = 0.05)
```

## Arguments

- n:

  Number of firms. Default 3000.

- K:

  Number of components. Default 3.

- main:

  Main effects of the components (recycled). Default
  `c(0.30, 0.15, 0.10)`.

- complementarity:

  Effect of holding all components on top of the main effects (the true
  superadditivity contrast). Default 0.20.

- alpha:

  Adoption intercepts (recycled); lower values give rarer
  configurations. Default 0 for every component.

- confounding:

  Strength of the dependence of adoption on size and age. Default 0.8.

- rho:

  Strength of the common adoption factor. Default 1.

- sigma:

  Standard deviation of the continuous outcome's error. Default 1.

- n_sector, n_country:

  Number of sectors and countries. Defaults 8 and 10.

- weights:

  Simulate survey weights? `TRUE` (default): gamma distributed,
  independent of the outcomes; `"informative"`: correlated with size
  (see Details); `FALSE`: all weights 1.

- nonlinear:

  Add nonlinear confounding: the term
  `h = (x1^2 - 1) / sqrt(2) + 1.5 (1{x2 > 0} - 0.5)` enters adoption
  (times `confounding`) and both outcomes (times 0.8 and 0.5), so that
  models linear in `x1` and `x2` are misspecified. Default `FALSE`.

- seed:

  Optional seed (set with
  [`set.seed()`](https://rdrr.io/r/base/Random.html)).

- n_survey:

  Number of surveys (for example economy-years), nested in the
  countries. Default 0 (no survey layer). With surveys, the data gain a
  `survey` column and firms of one survey can share shocks (see
  `survey_sd` and `tau_sd`), the setting in which survey-clustered
  standard errors
  ([`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md))
  are needed.

- survey_sd:

  Standard deviation of survey intercepts in `y`. Default 0.

- tau_sd:

  Standard deviation of survey-level effect heterogeneity: the effects
  on `y` of firms in survey `g` are `tau(s) (1 + v_g)`,
  `v_g ~ N(0, tau_sd^2)`. Default 0.

- het:

  Firm-level effect heterogeneity in size: effects on `y` are multiplied
  by `1 + het * x1`. Default 0.

- sim:

  Output of `so_sim()`.

- population:

  `"pair"` (default): the effect of each configuration is averaged, with
  the weights `w`, over the firms in that configuration or the baseline,
  which is what DR
  ([`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  with `method = "dr"`) estimates on each two-arm subsample; `"all"`:
  averaged over all firms; `"overlap"`: the target of partialling-out
  DML with a clipped propensity score,
  `sum_i w_i e_i (1 - e_i) Delta_i / sum_i w_i [e_i (1 - et_i)^2 + (1 - e_i) et_i^2]`
  over the two-arm subsample, with `e_i` the true probability of the arm
  given the arm or the baseline and `et_i` its clipped value. For the
  continuous outcome (homogeneous effects) `"pair"` and `"all"` coincide
  and `"overlap"` differs only through clipping.

- clip:

  Clipping bound for `population = "overlap"`. Default 0.05.

## Value

A data frame with `firm_id`, covariates `x1`, `x2`, `x3`, `sector`,
`country`, components `c1`, ..., `cK`, the configuration code `config`,
outcomes `y` and `y_bin`, weights `w`, and `survey` when `n_survey > 0`.
Attributes: `truth` (true effects of every configuration relative to
`"0_..._0"` for both outcomes, see `so_truth()`) and `spec` (an
[`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
for the simulated components).

`so_truth()`: data frame of true configuration effects (relative to the
no-component configuration) for `y` (`ATE_y`) and `y_bin` (`ATE_y_bin`),
with attribute `superadditivity` (true superadditivity contrast for both
outcomes).

## Details

Data-generating process. Covariates: firm size `x1` and age `x2`
(standard normal), female ownership `x3` (Bernoulli 0.3), a sector
factor and a country factor with random effects. Component `k` is
adopted with probability
`plogis(alpha_k + confounding * (x1 + 0.5 x2) + rho * u + c_country)`,
where the shared draw `u` makes components positively correlated but
does not enter the outcomes, so effects are identified by the observed
covariates. The configuration effect is
`tau(s) = sum_k main_k s_k + complementarity * prod_k s_k` (relative to
the no-component configuration), and

- continuous outcome
  `y = 10 + tau(s) + 0.8 x1 + 0.3 x2 + 0.2 x3 + sector + country + e`,
  `e ~ N(0, sigma^2)`;

- binary outcome `y_bin = 1{-0.5 + tau(s) + 0.5 x1 + country + v > 0}`
  with `v ~ N(0, 1)` (probit).

With `weights = "informative"`, the gamma weights are multiplied by
`exp(-0.5 x1)` (larger firms over-sampled, as in the WBES size strata),
so the weights are correlated with size and, through it, with the
outcomes and, with `het`, with the effects. With heterogeneous effects
(`het`, `tau_sd`) the true effects on `y` are weighted means of the
firm-level effects over the relevant population (`so_truth()`). The
defaults reproduce the data sets of earlier versions exactly.

## Examples

``` r
s <- so_sim(n = 1000, seed = 1)
head(s)
#>   firm_id         x1          x2 x3 sector country c1 c2 c3         y y_bin
#> 1       1 -0.6264538  1.13496509  0     S7     C05  0  0  0  8.634208     1
#> 2       2  0.1836433  1.11193185  0     S8     C06  0  1  1 11.872032     0
#> 3       3 -0.8356286 -0.87077763  0     S7     C06  0  0  1 11.018656     0
#> 4       4  1.5952808  0.21073159  0     S2     C09  1  1  1 12.697950     1
#> 5       5  0.3295078  0.06939565  1     S8     C09  0  0  0  9.671483     1
#> 6       6 -0.8204684 -1.66264885  0     S5     C09  0  1  1  8.786232     0
#>           w config
#> 1 0.5238676  0_0_0
#> 2 1.2022619  0_1_1
#> 3 0.6369282  0_0_1
#> 4 1.0112102  1_1_1
#> 5 0.7792604  0_0_0
#> 6 0.3520853  0_1_1
so_truth(s)
#>   configuration ATE_y  ATE_y_bin
#> 1         0_0_0  0.00 0.00000000
#> 2         0_0_1  0.10 0.02715949
#> 3         0_1_0  0.15 0.04041218
#> 4         0_1_1  0.25 0.06976085
#> 5         1_0_0  0.30 0.08098948
#> 6         1_0_1  0.40 0.11768767
#> 7         1_1_0  0.45 0.13031171
#> 8         1_1_1  0.75 0.22459853
table(s$config)
#> 
#> 0_0_0 0_0_1 0_1_0 0_1_1 1_0_0 1_0_1 1_1_0 1_1_1 
#>   214    99    84    92   103    92    89   227 
```
