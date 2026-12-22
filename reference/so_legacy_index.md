# Specifications of the eight WBES ECA-MENA strategy-index studies

Returns the
[`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
specification of one of the eight ECA-MENA strategy-index studies on the
2019-2020 WBES surveys of Europe, Central Asia and MENA (41 economies,
9,710 firms, Green Economy Module): components, configuration labels,
the original causal design and contrasts, and the analysis settings of
the replication packages (outcomes, controls, weights, cross-fitting,
samples).

## Usage

``` r
so_legacy_index(
  index = c("EVMSSI", "ISVI", "FIVI", "EMSI", "UMSI", "CO2MSI", "GSVI", "SGPII")
)

so_legacy_indices()
```

## Arguments

- index:

  One of `"EVMSSI"`, `"ISVI"`, `"FIVI"`, `"EMSI"`, `"UMSI"`, `"CO2MSI"`,
  `"GSVI"`, `"SGPII"`.

## Value

`so_legacy_index()`: an `so_index` object. `so_legacy_indices()`: a data
frame summarising the eight studies.

## Details

The designs are those of the original studies, which follow the
cell-size rules of
[`so_choose_design()`](https://brassbe1982.github.io/StratOrient/reference/so_cells.md)
with one judgement call: ISVI (77% of firms with no component) used the
standard design without the optional interaction panel that GSVI (75%)
added. EMSI and SGPII components are decoded from the digits of the
stored index; SGPII bit 3 (political ties, WBES item OCTMBEAPP) is
stored in the extract as `WebOrAPP`, and the two must agree.

## Examples

``` r
so_legacy_index("FIVI")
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
