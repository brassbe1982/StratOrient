# StratOrient plug-in contract

This file defines the interface that front ends, chiefly the Shiny
platform **StratOrientapp** (WP-8) and its integration in *Advanced
Economics of Strategy – Analytics Platform v 4.0*, may rely on. Anything
not listed here is internal and may change without notice. Changes to
the items below are recorded in `NEWS.md` and, while the version is
below 1.0.0, may happen at a minor version change.

Version of the contract: 2 (StratOrient 0.0.0.9008; version 1 was
0.0.0.9007).

## 1. Data

| Function | Input | Output |
|----|----|----|
| `wbes_read_standardized(path, select, prepare)` | CSV, Stata (`haven`) or R file | data frame with `iso3`, `year`, `survey` added |
| `wbes_analysis_sample(data, raw, join, weights, verbose)` | prepared data frame | analysis sample: outcomes, controls, weight `w` |
| `wbes_coverage(items, threshold, by)` | item codes | coverage by survey |
| `wbes_asked(item, iso3, year)` | item, economy, year | logical |

Reference tables (lazy data): `wbes_items`, `wbes_derived`,
`wbes_surveys`, `wbes_countries` (with ISO3 codes for mapping),
`wbes_availability`, `fx_wdi`, `fx_supplement`, `fx_survey_adjust`,
`us_deflator`. `wbes_example` is simulated and is the only firm-level
data shipped.

**No microdata.** A front end must never bundle, cache to a public
location or upload WBES microdata. Users load their own licensed files.

## 2. Indices

- `so_index(name, components, labels, ...)` and
  `so_catalogue_index(index)` return an object of class `so_index` with
  at least `name`, `components` (named character), `K`, `configurations`
  (character, `"0_1_1"` form, bit order of `components`), `labels`,
  `design` (`so_design`) and `contrasts` (named list of `so_contrast`).
- `so_build(data, spec)` adds the column `spec$name` (factor with levels
  `spec$configurations`, `NA` when any component is missing or not
  asked).
- `so_cells(data, spec, by, weights, small)` and
  `so_choose_design(cells, spec)`.

## 3. Results objects

### `so_ate` (from `so_ate()` and `so_ate_joint()`)

| Element | Content |
|----|----|
| `results` | data frame: column named `spec$name` (configuration), `outcome`, `ATE`, `SE`, `tstat`, `n`, `SE_design`, and `SE_cluster` when the fit carries clusters |
| `psi` | named list (`"outcome|configuration"`) of data frames `id`, `W`, `n`, `psi` (influence values) |
| `method` | `"dr"`, `"dml"` or `"aipw_joint"` |
| `panel` | `"primary"`, `"interaction"` or `"joint"` |
| `baseline`, `arms`, `outcomes`, `spec`, `label` | as named |
| `settings` | list of the estimation settings, including `learner`, `trim` and, with clusters, `cluster` (the cluster column) |
| `cluster` | (with clusters only) named character vector: the cluster of each firm in the fit |
| `means` | ([`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md) only) mean potential outcomes with `SE`, `SE_design` |

Clusters come from `cluster = "survey"` in
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
/
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md),
or from `so_cluster_se(fit, data, cluster, id)` on an existing fit (no
re-estimation). Front ends should show `SE_cluster` when a fit has it
(the recommended standard error for WBES data, clustered by survey) and
`SE_design` otherwise.

### Other results

- `so_contrast_test(fit, contrast)`: data frame with `outcome`,
  `Surplus`, `SE`, `z`, `p`, `SE_design`, `z_design`, `SE_indep`, `sig`,
  plus `SE_cluster` and `z_cluster` when the fit carries clusters.
- `so_bootstrap(...)$estimates`: `outcome`, `target`, `estimate`,
  `SE_boot`, `lower`, `upper`, `B_valid`.
- `so_oster(...)`: `arm`, `baseline`, `outcome`, `n`, `beta_short`,
  `R2_short`, `beta_controls`, `R2_controls`, `Rmax`, `beta_star`,
  `delta_zero`, `robust`.
- [`so_wmeans()`](https://brassbe1982.github.io/StratOrient/reference/so_wmeans.md),
  [`so_dominance()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_mds()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_pareto()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_cei()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_pca()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_network()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md):
  as documented in their help pages.
- [`so_copula()`](https://brassbe1982.github.io/StratOrient/reference/so_copula.md):
  object of class `so_copula` (requires ‘TriCopula’).
- [`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md):
  object of class `so_pipeline`;
  [`so_write_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
  writes it with the file names of the WBES strategy-index series.

## 4. Reporting

- `so_effects_table(..., se, level, wide, digits)`: long or wide table.
  By default each fit uses `SE_cluster` when present and `SE_design`
  otherwise (long column `se_type`; attributes `se_type` and `cluster`).
- `so_export_table(x, file, caption, note, digits)`: format from the
  extension (`csv`, `tex`, `md`, `html`, `docx`).

## 5. Reproducibility

- Every estimator takes `seed`; cross-fitting folds use
  `set.seed(seed)`, and ranger forests their own `seed` (default 42).
- Long computations
  ([`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md),
  deep forests on the full Standardized Dataset) should run
  asynchronously in a front end.

## 6. Maps

Maps in front ends use Natural Earth boundaries (public domain) joined
on `iso3`, with no third-party map tiles, so figures can be published
without copyright restrictions.
