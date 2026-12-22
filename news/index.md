# Changelog

## StratOrient 0.1.1

First CRAN submission. Adds inference for pairwise contrasts, clipping
and few clusters, and a tuning option for random forests.

- [`so_learner_ranger()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  gains `mtry`, the number of covariate columns considered at each split
  (an integer or a function of the number of columns). The default,
  `NULL`, keeps the ‘ranger’ default, so results of earlier versions are
  reproduced exactly. With many dummy columns the default under-fits;
  for joint AIPW where generalised propensities are clipped, the
  estimate for the clipped firms is the outcome model’s extrapolation,
  and a larger `mtry` reduced that error in simulations.

- [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
  and
  [`wbes_read_gem()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
  return plain columns from Stata files with ‘haven’ 2.6.0 or later,
  which attaches a `haven_meta` object to every column.

- New
  [`so_gap_test()`](https://brassbe1982.github.io/StratOrient/reference/so_gap_test.md):
  tests whether a contrast of pairwise effects
  ([`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md))
  equals the same contrast of joint effects
  ([`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)),
  using the firm-level differences of the two fits’ influence values
  (survey-clustered when both fits carry clusters). Under effect
  heterogeneity that covaries with membership of the pair populations
  the pairwise contrast is not an interaction in any one population.

- New
  [`so_wild_cluster()`](https://brassbe1982.github.io/StratOrient/reference/so_wild_cluster.md):
  few-cluster inference for arms and contrasts of a clustered fit: CR1
  standard errors with t(G - 1) critical values, a restricted wild
  cluster bootstrap-t p-value and an unrestricted wild bootstrap-t
  interval on the cluster sums of the influence values (Webb, Rademacher
  or Mammen weights), and `top_share`, a flag for degenerate clustered
  standard errors.

- `clip_se = TRUE` (still experimental and off by default) now uses a
  cross-fit-exact clipping term: in every fold the outcome model’s own
  Gram matrix and in-sample residuals. The 0.0.0.9010 approximation
  remains available as `clip_se = "full"`. Validation (3 Dec 2026):
  calibrated with one covariate (SE/SD 1.03, was 0.66) and no worse than
  the uncorrected SEs against two survey bootstraps on real data, but
  still short of calibration with about 35 covariates and rare cells
  (SE/SD 0.70-0.90, was 0.48-0.64), so it is not the default.

Planned for a later version: a ‘grf’ learner and estimators for the WBES
panel subset (firms re-interviewed across waves).

## StratOrient 0.1.0

Release candidate (3 December 2026; not submitted to CRAN).

- ‘TriCopula’ (GitHub only) is no longer in Suggests:
  [`so_copula()`](https://brassbe1982.github.io/StratOrient/reference/so_copula.md)
  looks it up at run time and explains how to install it when it is
  missing.
- The second Monte Carlo study’s summaries now ship in
  `inst/montecarlo/results/` (`mc_v2_summary.csv` and the
  superpopulation coverage files), next to the first study’s
  `mc_summary.csv`.
- Documentation: the eight ECA-MENA strategy-index studies are described
  as the original studies (they are working papers); DESCRIPTION
  rewritten and ORCID added.

## StratOrient 0.0.0.9010

### Clipping: reported share and an experimental standard-error term

- [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  and
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  report `clipped`, the share of firms whose propensity is clipped.
  Where the propensity is clipped the AIPW score is not orthogonal to
  the error of the outcome models, so influence-value standard errors
  can be wrong (simulation with a correct linear model: SE/SD 0.66 with
  54% of a pair clipped at the default 0.05). With a large share, check
  the standard errors with
  [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md).
- New argument `clip_se` (experimental, default `FALSE`) adds the
  first-order term for linear outcome models. It restored coverage in
  that simulation (SE/SD 1.03) and matched a survey bootstrap on a full
  application sample, but under-stated uncertainty in a subgroup with
  many factor controls and few treated firms, so it is off by default.
  Default results are unchanged.

## StratOrient 0.0.0.9009

### Simulation design for the second Monte Carlo study

- [`so_sim()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md)
  gains `n_survey` (surveys nested in countries, with a `survey`
  column), `survey_sd` (survey intercepts), `tau_sd` (survey-level
  effect heterogeneity), `het` (effect heterogeneity in size) and
  `weights = "informative"` (weights falling with size, as in the WBES
  size strata). The defaults reproduce earlier data sets exactly.
- [`so_truth()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md)
  returns weighted means of the firm-level effects when effects are
  heterogeneous (pair, all-firm and overlap populations).
- New `inst/montecarlo/mc_v2.R` and `mc_v2_summarise.R`: 1,000
  replications, sample-size grid up to n = 20,000, informative weights,
  heterogeneous effects, survey clustering, and the WP-7 estimators
  (joint AIPW, stacked and trimmed DR), with coverage of `SE`,
  `SE_design` and `SE_cluster`.
- Finding used in the tests: survey intercepts cancel in the AIPW
  influence function, so `SE_cluster` exceeds `SE_design` mainly when
  effects vary across surveys.

## StratOrient 0.0.0.9008

### Survey-clustered standard errors

- New
  [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md):
  cluster-robust standard errors (`SE_cluster`) for
  [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  and
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  fits, computed from the stored influence values, so existing fits gain
  them without re-estimation. With singleton clusters `SE_cluster`
  equals `SE_design`.
- [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  and
  [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  gain `cluster = NULL`; with a cluster column (for example `"survey"`)
  they add `SE_cluster`. The default leaves results identical to earlier
  versions.
- [`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
  reports `SE_cluster` and `z_cluster` when the fit carries clusters.
- [`so_effects_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  now uses `SE_cluster` by default when a fit has it, and `SE_design`
  otherwise; the long table gains `se_type`. The default note of
  [`so_export_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  names the standard errors shown.
- Why: in the Standardized-Dataset application, a survey-cluster
  bootstrap gave standard errors 1.16 to 1.79 times `SE_design`, and
  `SE_cluster` was within 0.83 to 1.14 of the bootstrap.

## StratOrient 0.0.0.9007

### Bug fixes

- [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
  no longer truncates contrast names that contain `|`
  (e.g. `"OVD x LOAN | account"`) in the `target` column.

### Improved estimators, reporting and vignettes (WP-7)

Estimators recommended by the independent Monte Carlo review:

- [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md):
  joint multi-valued AIPW (Cattaneo, 2010). Every configuration’s mean
  potential outcome is estimated on one population, with a generalised
  propensity score (multinomial logit with ‘nnet’, or one-versus-rest
  learner probabilities). Contrasts then compare effects on the same
  firms.
- [`so_learner_stack()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md):
  convex stacking of learners (for example a linear model and a deep
  forest), with weights chosen by inner cross-validation. It can be used
  for the outcome model and, with `ps_dr = "learner"`, for a flexible DR
  propensity model.
- `so_ate(trim = )`: Crump et al. (2009) trimming of firms with extreme
  cross-fitted propensities. The default `NULL` leaves earlier results
  unchanged.
- [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md):
  firm or cluster bootstrap standard errors and percentile intervals for
  effects and contrasts, re-estimating the nuisance models on every
  resample.
- [`so_oster()`](https://brassbe1982.github.io/StratOrient/reference/so_oster.md):
  Oster (2019) coefficient-stability bounds.

Reporting:

- [`so_effects_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  (long or wide, published layout) and
  [`so_export_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  (CSV, LaTeX, Markdown, HTML, Word).
- Four vignettes: getting started, the WBES workflow, configuration
  effects and sensitivity, and replication of the eight ECA-MENA
  studies.

## StratOrient 0.0.0.9006

### Standardized-Dataset workflow and copula model (WP-6)

- [`wbes_analysis_sample()`](https://brassbe1982.github.io/StratOrient/reference/wbes_analysis_sample.md):
  one step from ComprehData5 to an analysis sample (imputation undone
  with the raw file, raw items joined, outcomes, controls, catalogue
  columns, weights).
- [`so_trends()`](https://brassbe1982.github.io/StratOrient/reference/so_trends.md),
  [`so_overlap()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md),
  [`so_balance()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md),
  [`so_placebo()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md):
  adoption by group and credibility diagnostics for configuration
  effects.
- [`so_copula()`](https://brassbe1982.github.io/StratOrient/reference/so_copula.md):
  trivariate copula regression of three performance outcomes on
  configuration dummies with the author’s ‘TriCopula’ package
  (Suggests), optionally with configuration-dependent outcome
  correlations.
- `so_truth(population = "overlap")`: the clip-aware overlap-weighted
  effect that partialling-out DML targets; the Monte Carlo summary
  judges each estimator against its own estimand (after an independent
  review).
- First application (project folder, not in the package): S-FIN on the
  Standardized Dataset, 231,270 firms in 165 economies.

## StratOrient 0.0.0.9005

### Replication pipeline (WP-5)

- [`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md):
  the full analysis of an index in one call (dominance, DR/DML effects
  on primary and interaction panels, contrasts, heterogeneity,
  agreement, E-values, alternative-weight rankings).
- [`so_write_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
  writes the results with the file names of the WBES strategy-index
  series;
  [`so_compare_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
  compares two folders of tables.
- [`so_replicate_legacy()`](https://brassbe1982.github.io/StratOrient/reference/so_replicate_legacy.md)
  and `inst/replication/replicate_legacy.R` replicate any of the eight
  ECA-MENA studies.
- Validation (PI decision: re-baseline to this machine): every table of
  the eight studies (149 tables) equals the output of each study’s own
  pipeline re-run on the same machine (maximum difference 7e-10).
- Monte Carlo summary shipped in `inst/montecarlo/results/` (200
  replications, five scenarios, seven estimators).

## StratOrient 0.0.0.9004

### Causal layer (WP-4)

- [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md):
  cross-fitted doubly robust (AIPW) and double machine learning
  (partialling-out) effects of each configuration against a baseline, on
  the two-arm subsample, with survey weights; primary and interaction
  panels; influence values stored. `SE` follows the WBES strategy-index
  series; `SE_design` is the linearisation standard error of the
  weighted moment.
- [`so_covariates()`](https://brassbe1982.github.io/StratOrient/reference/so_covariates.md),
  [`so_learner_ranger()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  (the series’ settings; ‘ranger’ in Suggests) and
  [`so_learner_lm()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  (no extra dependency).
- [`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
  (superadditivity and other contrasts with influence-function standard
  errors, series and design variants),
  [`so_heterogeneity()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md),
  [`so_agreement()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md),
  [`so_evalue()`](https://brassbe1982.github.io/StratOrient/reference/so_evalue.md),
  [`so_stars()`](https://brassbe1982.github.io/StratOrient/reference/so_stars.md).
- [`so_sim()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md)
  and
  [`so_truth()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md):
  simulated firms with known configuration effects and complementarity
  (optional nonlinear confounding);
  `inst/montecarlo/mc_configuration_effects.R` runs the Monte Carlo
  study.
- Verified: the package and each study’s own legacy estimators give
  identical results on the same machine (252 comparisons, maximum
  difference 0); every published Europe estimate and 782 of 1,176
  published estimates are reproduced exactly; 85 of 94 causal manuscript
  values pass (the others, in EMSI and UMSI, reflect the computing
  environment of the original runs).
- Anchor citations: Niankara (2024), Journal of Open Innovation:
  Technology, Market, and Complexity, added alongside Niankara et
  al. (2025).

## StratOrient 0.0.0.9003

### Descriptive and dominance layer (WP-3)

- [`so_wmeans()`](https://brassbe1982.github.io/StratOrient/reference/so_wmeans.md):
  weighted mean outcomes by configuration with Kish standard errors and
  small-cell flags.
- [`so_dominance()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_mds()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_wins()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_pareto()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_cei()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_pca()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_network()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md),
  [`so_network_sensitivity()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md):
  pairwise dominance, multidimensional dominance scores, wins by
  outcome, Pareto frontiers, entropy-weighted and principal-component
  composite indices, and dominance networks with degree and eigenvector
  centrality (‘igraph’ in Suggests).
- [`so_dominance_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance_tables.md):
  Tables 3, 4, 5, 6, 9, 13, A1 and A2 of the WBES strategy-index series
  in one call;
  [`so_describe()`](https://brassbe1982.github.io/StratOrient/reference/so_describe.md)
  and
  [`so_correlations()`](https://brassbe1982.github.io/StratOrient/reference/so_describe.md)
  for Tables 1 and A3.
- [`so_gem_samples()`](https://brassbe1982.github.io/StratOrient/reference/so_gem_samples.md)
  now applies the legacy preprocessing (within-sample winsorising of
  revenue growth, the `w` weight, median-filled controls).
- Verified against the eight studies: all tables equal the published
  outputs of six studies to machine precision, and every descriptive and
  dominance value checked in the eight manuscripts (106 values, ISVI
  included) is reproduced.
- The DESCRIPTION, package help page and README now describe the
  Strategic Orientation Economics research programme (BRASS Digital
  Lab), the doctoral course Advanced Economics of Strategy (Al Ain
  University) and its analytics platform.

## StratOrient 0.0.0.9002

### Index layer (WP-2)

- [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md),
  [`so_configurations()`](https://brassbe1982.github.io/StratOrient/reference/so_configurations.md),
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md):
  define any K-component orientation index and build its `2^K`
  configurations, with consistency checks against stored codes, decoding
  from code digits, cross-checks with a second column, and masking of
  components not asked in a WBES survey.
- [`so_design()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md),
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md),
  [`so_contrast_superadditivity()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md):
  causal designs (standard, alternative baseline, rare adoption;
  optional interaction panel) and complementarity contrasts.
- [`so_cells()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
  and
  [`so_choose_design()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md):
  cell audits and the design rules of the WBES strategy-index series.
- [`so_legacy_index()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md),
  [`so_legacy_indices()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md),
  [`so_gem_samples()`](https://brassbe1982.github.io/StratOrient/reference/so_gem_samples.md):
  the eight published ECA-MENA specifications (EVMSSI, ISVI, FIVI, EMSI,
  UMSI, CO2MSI, GSVI, SGPII) and their samples. Verified on the
  extracts: components agree with the stored indices for every firm, and
  cell counts and weighted shares equal each study’s published adoption
  table.
- [`so_catalogue()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md),
  [`so_catalogue_index()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md),
  [`so_catalogue_prepare()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md):
  proposed indices for the Standardized Dataset (S-FIN, S-MKT, S-TECH,
  S-GOV, S-MGT, S-GRN).
- [`so_score()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
  (count, share, normalised, entropy, PCA) and
  [`so_typology()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
  (deterministic k-means types).

## StratOrient 0.0.0.9001

### Data layer (WP-1)

- Metadata on the WBES Standardized Dataset: `wbes_items`,
  `wbes_derived`, `wbes_surveys` (471 surveys, 181 economies,
  2006-2026), `wbes_countries` and `wbes_availability` (share of firms
  asked, per survey and item).
- [`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md),
  [`wbes_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
  and
  [`wbes_coverage()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md):
  treated files impute items that were not asked in a survey; masking
  sets them back to `NA`.
- [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md),
  [`wbes_read_gem()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md),
  [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md),
  [`wbes_iso3()`](https://brassbe1982.github.io/StratOrient/reference/wbes_iso3.md).
- Currency: `fx_wdi` (WDI exchange rates, PPP factors and GDP
  deflators), `us_deflator`, `fx_gem_legacy` (rates of the eight
  2019-2020 ECA-MENA studies), `fx_survey_adjust` (17 audited survey
  corrections: redenominations, surveys recorded in US dollars,
  unresolved units),
  [`wbes_to_usd()`](https://brassbe1982.github.io/StratOrient/reference/wbes_to_usd.md)
  and
  [`wbes_sales_growth()`](https://brassbe1982.github.io/StratOrient/reference/wbes_sales_growth.md)
  (real, annualised).
- [`wbes_outcomes()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md),
  [`wbes_controls()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md),
  [`wbes_design()`](https://brassbe1982.github.io/StratOrient/reference/wbes_design.md)
  and
  [`so_winsorize()`](https://brassbe1982.github.io/StratOrient/reference/so_winsorize.md).
- `wbes_example`: simulated firm data in the ComprehData5 layout.
- `fx_supplement`: 10 documented rates (Taiwan 2023-2024; Uzbekistan
  2007, 2008 and 2012; 2024 for Afghanistan, Guinea, Mauritania, Malawi
  and Somalia), so every survey now has a rate for its reference fiscal
  year.
- `wbes_to_usd(fiscal_year = "firm")` uses each firm’s fiscal-year close
  (`a20y`); `hypotheses = TRUE` applies recorded leading hypotheses
  (Madagascar
  2022. for sensitivity analysis only.
- Somalia 2025 is recorded in US dollars (`fx_survey_adjust`, 18
  corrections).
- [`wbes_mask_imputed()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_imputed.md)
  undoes ComprehData5 firm-level imputation using the raw file (8.7% of
  sales were filled with one median pooled across currencies).

## StratOrient 0.0.0.9000

- Package infrastructure (WP-0).
