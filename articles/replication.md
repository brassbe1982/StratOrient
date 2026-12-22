# Replicating the eight ECA-MENA strategy-index studies

Eight studies apply the configurational framework to the 2019-2020 WBES
surveys of Europe and Central Asia (ECA) and the Middle East and North
Africa (MENA), using the Green Economy module. StratOrient contains
their specifications and reproduces their pipelines: samples,
descriptive and dominance tables, and doubly robust and double machine
learning effects.

``` r

library(StratOrient)
so_legacy_indices()[, c("index", "components", "design")]
#>    index
#> 1 EVMSSI
#> 2   ISVI
#> 3   FIVI
#> 4   EMSI
#> 5   UMSI
#> 6 CO2MSI
#> 7   GSVI
#> 8  SGPII
#>                                                                           components
#> 1                                 MBOTA=inBusMembOrgaTraAssoc; IRQC=iQCert; OWMA=Web
#> 2                         CIR=ClosedRnDInnov; OIR=OpenRnDInnov; OIK=OpenKnownlgInnov
#> 3          CSAO=ChecAndORSavAccOwnshp; OF=OverDraftFacility; CLLFI=CredLineLoanFInst
#> 4                                                ECM3Y=ECM3Y; ECT3Y=ECT3Y; AEEM=AEEM
#> 5                               EM=Enrgy_Mgt; WM=Water_MGT; WR=WasteMinMGt_Recycling
#> 6                CE3Y=CO2Emit3y; CMSC3Y=CO2MonitSupChain3y; CET3Y=CO2EmissionTargt3y
#> 7 SOMECCI=ClimateStratObj; MRECCI=ManagRespEnvClimChg; CRCAES=CustomReqCertAdhEnvStd
#> 8                                                    FWBS=FWBS; BDSB=BDSB; POLT=POLT
#>                                                                                                       design
#> 1                                                                          standard (baseline 0_0_0, 7 arms)
#> 2                                                                          standard (baseline 0_0_0, 7 arms)
#> 3 alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#> 4                                                                          standard (baseline 0_0_0, 7 arms)
#> 5                                                                          standard (baseline 0_0_0, 7 arms)
#> 6        rare_adoption (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#> 7             standard (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#> 8                                                                          standard (baseline 0_0_0, 7 arms)
```

The strategy domain of each index:

``` r

idx <- so_legacy_indices()$index
data.frame(index = idx,
           domain = vapply(idx, function(i) so_legacy_index(i)$description, ""),
           row.names = NULL)
#>    index
#> 1 EVMSSI
#> 2   ISVI
#> 3   FIVI
#> 4   EMSI
#> 5   UMSI
#> 6 CO2MSI
#> 7   GSVI
#> 8  SGPII
#>                                                                                                                                                                domain
#> 1                                       External validation and market signalling: business association membership, international quality certification, own website.
#> 2                                                                           Open versus closed innovation sourcing: in-house R&D, contracted R&D, external knowledge.
#> 3                                      Formal financial inclusion: checking or savings account, overdraft facility, credit line or loan from a financial institution.
#> 4                                                        Energy management: energy consumption monitoring, energy targets, energy-efficiency measures (last 3 years).
#> 5                                                                                Resource-efficiency management: energy, water, and waste minimisation and recycling.
#> 6                                                   Carbon management: CO2 emissions measurement, supply-chain emissions monitoring, emission targets (last 3 years).
#> 7 Green strategic governance: climate strategic objectives, management responsibility for environment and climate, customer environmental certification requirements.
#> 8    Formal governance and political embeddedness: formal written business strategy, board of directors, political ties (bit 3 = WBES OCTMBEAPP, stored as WebOrAPP).
```

## 1. Specifications

Each specification records the components, the design (standard,
alternative baseline or rare adoption), the outcomes, the contrasts and
the estimator settings of the original study.

``` r

fivi <- so_legacy_index("FIVI")
fivi
#> <so_index> FIVI: 3 components, 8 configurations
#>   Formal financial inclusion: checking or savings account, overdraft
#>   facility, credit line or loan from a financial institution.
#>   Components (bit order):
#>     1. CSAO     <- ChecAndORSavAccOwnshp
#>     2. OF       <- OverDraftFacility
#>     3. CLLFI    <- CredLineLoanFInst
#>   Design: alternative_baseline (baseline 0_0_0, 7 arms) + interaction panel (baseline 1_0_0, arms 1_0_1 1_1_0 1_1_1)
#>   Contrasts: OF x CLLFI | account
#>   Reference: Niankara, I. Formal Financial Inclusion Strategies and
#>   Firm Performance in Europe, Central Asia and MENA: Account, Overdraft
#>   and Credit Portfolios in a Causal Multidimensional Dominance
#>   Framework. WBES 2019-2020 ECA-MENA surveys.
```

## 2. Running a replication

The studies use the World Bank’s licensed microdata, which must be
obtained from <https://www.enterprisesurveys.org/en/enterprisesurveys>.
With the extract in a local folder:

``` r

samples <- so_gem_samples("path/to/extract_folder")   # full sample, ECA, MENA
sapply(samples, nrow)
res <- so_replicate_legacy("FIVI", "path/to/extract_folder", out_dir = "FIVI_tables")
res$dominance$mds
```

[`so_replicate_legacy()`](https://brassbe1982.github.io/StratOrient/reference/so_replicate_legacy.md)
writes the tables in the original studies’ layout. It is a thin wrapper
around the general workflow, which works for any index:

``` r

res <- so_pipeline(samples, fivi, outcomes = fivi$settings$outcomes)
so_write_tables(res, "FIVI_tables")
```

## 3. Validating a replication

[`so_compare_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md)
compares two folders of tables cell by cell, with a tolerance. It
reports each file as passing or failing, with the rows and values that
differ, are missing or are extra.

``` r

cmp <- so_compare_tables("FIVI_tables", "path/to/reference_tables", tol = 1e-8)
table(cmp$status)
```

The runnable example below compares a folder with itself:

``` r

spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility",
                          LOAN = "k8"))
d <- so_build(wbes_outcomes(wbes_example), spec)
d <- d[!is.na(d$FIN), ]; d$w <- d$wt_rs
res <- so_pipeline(list(Full = d), spec, c("lnSales_usd", "sales_growth"),
                   alt_weights = NULL, causal = FALSE)
out <- file.path(tempdir(), "fin_tables")
so_write_tables(res, out)
so_compare_tables(out, out)[, c("file", "rows", "status")]
#>                              file rows status
#> 1              tab02_adoption.csv    8   PASS
#> 2   tab03_weighted_means_full.csv    8   PASS
#> 3                   tab04_mds.csv    8   PASS
#> 4     tab05_composite_indices.csv    8   PASS
#> 5    tab05b_composite_weights.csv    2   PASS
#> 6    tab06_network_centrality.csv    8   PASS
#> 7  tab06b_network_sensitivity.csv    8   PASS
#> 8       tab13_pareto_frontier.csv    1   PASS
#> 9   tabA1_pairwise_sales_diff.csv    8   PASS
#> 10       tabA2_wins_breakdown.csv    8   PASS
#> 11         tabA3_correlations.csv    5   PASS
```

## 4. What the validation found

Run on the same machine, the package reproduces the original analysis
scripts exactly, for all eight studies and all their tables. Some values
of the original studies differ slightly from both, because they were
computed in a different software environment, where random-forest
nuisance models and cross-fitting folds depend on library versions. The
package’s replication scripts
(`system.file("replication", package = "StratOrient")`) record the
reference runs used.

## 5. From the studies to new analyses

The original studies use one cross-section and the Green Economy module.
For new work on all surveys of the Standardized Dataset, see
[`vignette("wbes-workflow")`](https://brassbe1982.github.io/StratOrient/articles/wbes-workflow.md)
for the data layer and
[`vignette("causal-effects")`](https://brassbe1982.github.io/StratOrient/articles/causal-effects.md)
for the estimators added since the studies: joint multi-arm AIPW,
stacked learners, trimming, bootstrap standard errors and Oster bounds.
