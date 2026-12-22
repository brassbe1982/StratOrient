# Test of the gap between pairwise and joint contrasts (Proposition A)

A contrast of pairwise effects
([`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md):
each arm against the baseline on its own two-configuration subsample)
estimates `L_pair = sum_s c_s E{tau_s(X) | S in {s, b}}`, while the same
contrast of joint effects
([`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md):
one population) estimates the all-firm contrast
`L_all = sum_s c_s E{tau_s(X)}`. They differ by
`sum_s c_s Cov{tau_s(X), w_s(X)}`, with
`w_s(x) = {p_s(x) + p_b(x)} / P(S in {s, b})` the density ratio of the
pair population: under effect heterogeneity that covaries with
membership of the pair populations, a pairwise superadditivity contrast
can differ from zero although the interaction is zero for every firm.

## Usage

``` r
so_gap_test(
  pair,
  joint,
  contrast,
  outcomes = intersect(pair$outcomes, joint$outcomes),
  name = "",
  wild = FALSE,
  B = 999L,
  type = c("webb", "rademacher", "mammen"),
  seed = 1L
)
```

## Arguments

- pair:

  An
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  result (method `"dr"` or `"dml"`).

- joint:

  An
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  result on the same firms (same `id`) and with the same baseline.

- contrast:

  An
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  object.

- outcomes:

  Outcomes. Default: those common to both fits.

- name:

  Contrast name stored in the result.

- wild:

  Add the wild cluster bootstrap p-value (clustered fits only)? Default
  `FALSE`.

- B, type, seed:

  Wild bootstrap settings, see
  [`so_wild_cluster()`](https://brassbe1982.github.io/StratOrient/reference/so_wild_cluster.md).

## Value

Data frame with `Contrast`, `outcome`, `L_pair`, `L_joint`, `Gap`, `SE`,
`z`, `p`, `sig`, `n_firms` and, with clusters, `SE_cluster`,
`z_cluster`, `G`, `p_t` (CR1 with `t(G - 1)`) and, with `wild`,
`p_wild`.

## Details

`so_gap_test()` estimates the gap `D = L_pair - L_all` and tests
`D = 0`. Both fits are linear in their firm-level influence values, so
`D` has influence value `phi_pair_i - phi_joint_i`, where
`phi_i = sum_s c_s W_is psi_is / n_s` sums the firm's contributions over
the arms of each fit (baseline firms enter every pairwise arm);
`SE = sqrt(sum_i (phi_pair_i - phi_joint_i)^2)`. With clusters in both
fits the contributions are summed within clusters (`SE_cluster`), and
the few-cluster columns of
[`so_wild_cluster()`](https://brassbe1982.github.io/StratOrient/reference/so_wild_cluster.md)
are added. A rejection says that the pairwise contrast is not an
interaction in the all-firm population; it does not say which one is
"right".

## Examples

``` r
s <- so_sim(n = 1500, seed = 5, het = 0.5, complementarity = 0, weights = FALSE)
spec <- attr(s, "spec")
pw <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm(), controls = c("x1", "x2"))
jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm(), controls = c("x1", "x2"))
so_gap_test(pw, jt, so_contrast_superadditivity(3), name = "superadditivity")
#>          Contrast outcome    L_pair    L_joint        Gap        SE          z
#> 1 superadditivity       y -0.101148 0.09231039 -0.1934584 0.3298374 -0.5865264
#>           p sig n_firms
#> 1 0.5575218        1500
```
