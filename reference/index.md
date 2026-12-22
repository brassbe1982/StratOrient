# Package index

## Indices and configurations

- [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  : Define a strategic-orientation index
- [`so_design()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  [`so_contrast()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  [`so_contrast_superadditivity()`](https://brassbe1982.github.io/StratOrient/reference/so_design.md)
  : Causal designs and contrasts for orientation indices
- [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)
  : Build the configuration variable of an orientation index
- [`so_configurations()`](https://brassbe1982.github.io/StratOrient/reference/so_configurations.md)
  : Configuration codes of a K-component index
- [`so_cells()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
  [`so_choose_design()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
  : Configuration cell counts and design choice
- [`so_score()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
  [`so_typology()`](https://brassbe1982.github.io/StratOrient/reference/so_score.md)
  : Continuous scores and typologies of an orientation index
- [`so_catalogue_index()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)
  [`so_catalogue()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)
  [`so_catalogue_prepare()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)
  : Orientation indices for the WBES Standardized Dataset

## WBES data preparation

- [`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
  [`wbes_read_gem()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
  : Read WBES data files
- [`wbes_prepare()`](https://brassbe1982.github.io/StratOrient/reference/wbes_prepare.md)
  : Add survey identifiers to WBES data
- [`wbes_analysis_sample()`](https://brassbe1982.github.io/StratOrient/reference/wbes_analysis_sample.md)
  : Prepare a WBES Standardized-Dataset analysis sample
- [`wbes_join_raw()`](https://brassbe1982.github.io/StratOrient/reference/wbes_join_raw.md)
  : Bring raw WBES items into a treated data frame
- [`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
  [`wbes_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
  [`wbes_coverage()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
  : Which WBES items were asked in which survey
- [`wbes_mask_imputed()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_imputed.md)
  : Undo firm-level imputation using the raw file
- [`wbes_to_usd()`](https://brassbe1982.github.io/StratOrient/reference/wbes_to_usd.md)
  : Convert WBES monetary items to US dollars
- [`wbes_sales_growth()`](https://brassbe1982.github.io/StratOrient/reference/wbes_sales_growth.md)
  : Real sales growth of WBES firms
- [`wbes_outcomes()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md)
  [`wbes_controls()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md)
  : Standard firm performance outcomes and controls
- [`wbes_design()`](https://brassbe1982.github.io/StratOrient/reference/wbes_design.md)
  : Survey weights and clusters for pooled WBES analyses
- [`wbes_iso3()`](https://brassbe1982.github.io/StratOrient/reference/wbes_iso3.md)
  : Convert WBES country names to ISO3 codes

## Description and dominance

- [`so_describe()`](https://brassbe1982.github.io/StratOrient/reference/so_describe.md)
  [`so_correlations()`](https://brassbe1982.github.io/StratOrient/reference/so_describe.md)
  : Descriptive statistics and correlations
- [`so_wmeans()`](https://brassbe1982.github.io/StratOrient/reference/so_wmeans.md)
  : Weighted mean outcomes by configuration
- [`so_trends()`](https://brassbe1982.github.io/StratOrient/reference/so_trends.md)
  : Adoption of orientation configurations by group
- [`so_dominance()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_mds()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_wins()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_pareto()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_cei()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_pca()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_network()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  [`so_network_sensitivity()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance.md)
  : Multidimensional dominance analysis of configurations
- [`so_dominance_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_dominance_tables.md)
  : Summary tables of the dominance analysis

## Configuration effects

- [`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
  : Causal effects of orientation configurations
- [`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
  : Joint multi-valued AIPW estimation of configuration effects
- [`so_covariates()`](https://brassbe1982.github.io/StratOrient/reference/so_covariates.md)
  : Covariate matrix for configuration-effect estimation
- [`so_learner_ranger()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  [`so_learner_lm()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  [`so_learner_stack()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
  : Nuisance learners for configuration effects
- [`so_copula()`](https://brassbe1982.github.io/StratOrient/reference/so_copula.md)
  : Joint copula model of three performance outcomes

## Contrasts and complementarity

- [`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
  [`so_heterogeneity()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
  [`so_agreement()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
  : Tests of contrasts, heterogeneity and agreement of configuration
  effects
- [`so_gap_test()`](https://brassbe1982.github.io/StratOrient/reference/so_gap_test.md)
  : Test of the gap between pairwise and joint contrasts (Proposition A)

## Survey and few-cluster inference

- [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md)
  : Cluster-robust (survey-clustered) standard errors for configuration
  effects
- [`so_wild_cluster()`](https://brassbe1982.github.io/StratOrient/reference/so_wild_cluster.md)
  : Few-cluster inference for configuration effects: wild cluster
  bootstrap
- [`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
  : Bootstrap standard errors for configuration effects

## Diagnostics and sensitivity

- [`so_overlap()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md)
  [`so_balance()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md)
  [`so_placebo()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md)
  : Overlap, balance and placebo diagnostics for configuration effects
- [`so_evalue()`](https://brassbe1982.github.io/StratOrient/reference/so_evalue.md)
  : E-values for configuration effects
- [`so_oster()`](https://brassbe1982.github.io/StratOrient/reference/so_oster.md)
  : Coefficient-stability bounds for configuration effects

## Pipeline and tables

- [`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md)
  : Run the full orientation analysis for an index
- [`so_effects_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  [`so_export_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
  : Tables of configuration effects for reports
- [`so_write_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
  [`so_compare_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
  : Write and compare result tables
- [`so_stars()`](https://brassbe1982.github.io/StratOrient/reference/so_stars.md)
  : Significance stars
- [`so_winsorize()`](https://brassbe1982.github.io/StratOrient/reference/so_winsorize.md)
  : Winsorise a numeric vector

## Replication of the ECA-MENA studies

- [`so_legacy_index()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md)
  [`so_legacy_indices()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md)
  : Specifications of the eight WBES ECA-MENA strategy-index studies
- [`so_gem_samples()`](https://brassbe1982.github.io/StratOrient/reference/so_gem_samples.md)
  : Read the 2019-2020 ECA-MENA samples of the legacy studies
- [`so_replicate_legacy()`](https://brassbe1982.github.io/StratOrient/reference/so_replicate_legacy.md)
  : Replicate one of the eight ECA-MENA strategy-index studies

## Simulation

- [`so_sim()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md)
  [`so_truth()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md)
  : Simulate firm data with known configuration effects

## Example data and WBES reference tables

- [`wbes_example`](https://brassbe1982.github.io/StratOrient/reference/wbes_example.md)
  : Simulated WBES-style firm data
- [`wbes_items`](https://brassbe1982.github.io/StratOrient/reference/wbes_items.md)
  : WBES Standardized Dataset items
- [`wbes_derived`](https://brassbe1982.github.io/StratOrient/reference/wbes_derived.md)
  : Derived variables of the treated Standardized Dataset (ComprehData5)
- [`wbes_surveys`](https://brassbe1982.github.io/StratOrient/reference/wbes_surveys.md)
  : WBES surveys in the Standardized Dataset
- [`wbes_countries`](https://brassbe1982.github.io/StratOrient/reference/wbes_countries.md)
  : WBES country names and ISO3 codes
- [`wbes_availability`](https://brassbe1982.github.io/StratOrient/reference/wbes_availability.md)
  : Item availability by WBES survey

## Exchange rates and deflators

- [`fx_wdi`](https://brassbe1982.github.io/StratOrient/reference/fx_wdi.md)
  : Exchange rates, PPP factors and GDP deflators for WBES economies
- [`fx_supplement`](https://brassbe1982.github.io/StratOrient/reference/fx_supplement.md)
  : Supplementary exchange rates
- [`fx_survey_adjust`](https://brassbe1982.github.io/StratOrient/reference/fx_survey_adjust.md)
  : Survey-level currency corrections
- [`fx_gem_legacy`](https://brassbe1982.github.io/StratOrient/reference/fx_gem_legacy.md)
  : Exchange rates of the 2019-2020 ECA-MENA strategy-index studies
- [`us_deflator`](https://brassbe1982.github.io/StratOrient/reference/us_deflator.md)
  : US GDP deflator

## Package

- [`StratOrient`](https://brassbe1982.github.io/StratOrient/reference/StratOrient-package.md)
  [`StratOrient-package`](https://brassbe1982.github.io/StratOrient/reference/StratOrient-package.md)
  : StratOrient: configurational analysis of firm strategic orientation
