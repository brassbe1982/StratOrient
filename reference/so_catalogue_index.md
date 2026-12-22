# Orientation indices for the WBES Standardized Dataset

Proposed orientation indices built from items of the periodic WBES
Standardized Dataset (so that they can be studied across many economies
and years, unlike the one-off Green Economy Module). `so_catalogue()`
lists them with their item coverage; `so_catalogue_index()` returns one
specification; `so_catalogue_prepare()` creates the component columns
that are not stored in `ComprehData5`.

## Usage

``` r
so_catalogue_index(
  index = c("S-FIN", "S-MKT", "S-TECH", "S-GOV", "S-MGT", "S-GRN")
)

so_catalogue(threshold = 0.5)

so_catalogue_prepare(data)
```

## Arguments

- index:

  Catalogue code: `"S-FIN"`, `"S-MKT"`, `"S-TECH"`, `"S-GOV"`, `"S-MGT"`
  or `"S-GRN"`.

- threshold:

  Share of firms answering for an item to count as asked in a survey
  (see
  [`wbes_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)).
  Default 0.5.

- data:

  A WBES data frame (treated or raw item names).

## Value

`so_catalogue_index()`: an
[`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
specification. `so_catalogue()`: a data frame with one row per index
(components, raw items, surveys in which all items were asked, first and
last year).

`so_catalogue_prepare()`: `data` with `exporter10` and `incorporated`
added when their source items (`d3c`, `legalStat` or `b1`) are present.

## Details

The catalogue is a proposal to be confirmed in applied work. Notes:

- S-FIN needs the yes/no credit item `k8` from the raw file (join it
  with
  [`wbes_join_raw()`](https://brassbe1982.github.io/StratOrient/reference/wbes_join_raw.md)):
  the `ComprehData5` column `LineCredORLoanFinInst` holds `k82`, a
  different item.

- S-MKT and S-GOV use columns made by `so_catalogue_prepare()`:
  `exporter10` (direct exports at least 10% of sales, `d3c`) and
  `incorporated` (shareholding company, legal status `b1` codes 1-2).

- S-MGT items were asked from 2018 and S-GRN items from 2021-2023 only;
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)
  sets the index to `NA` in surveys that did not ask them.

## Examples

``` r
so_catalogue()[, c("index", "components", "surveys_all_asked", "first_year")]
#>    index                                                  components
#> 1  S-FIN   ACC=ChecAndORSavAccOwnshp; OVD=OverDraftFacility; LOAN=k8
#> 2  S-MKT                         CERT=iCert; WEB=web; EXP=exporter10
#> 3 S-TECH     RND=RnDSpendgly; FLT=ForgLicenTechUse; TRN=formTraining
#> 4  S-GOV                  AUD=extAudit; CERT=iCert; INC=incorporated
#> 5  S-MGT KPI=PerfIndMonitorg; TGT=xtionProvisTarg; BON=PerfBonusTarg
#> 6  S-GRN                       CO2=C02Monitoring; ENM=EnergMgtMeas3y
#>   surveys_all_asked first_year
#> 1               409       2006
#> 2               471       2006
#> 3               304       2006
#> 4               470       2006
#> 5               141       2018
#> 6               158       2021
so_catalogue_index("S-FIN")
#> <so_index> S_FIN: 3 components, 8 configurations
#>   Formal financial inclusion: checking or savings account (k6),
#>   overdraft (k7), credit line or loan from a financial institution (raw
#>   k8). Proposal (StratOrient catalogue); confirm components before use.
#>   Components (bit order):
#>     1. ACC      <- ChecAndORSavAccOwnshp
#>     2. OVD      <- OverDraftFacility
#>     3. LOAN     <- k8
```
