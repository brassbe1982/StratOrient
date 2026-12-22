# Exchange rates of the 2019-2020 ECA-MENA strategy-index studies

The table used by the eight ECA-MENA strategy-index studies on the
2019-2020 ECA-MENA surveys (EVMSSI, ISVI, FIVI, EMSI, UMSI, CO2MSI,
GSVI, SGPII). It is identical in all eight replication packages and
equal to
[fx_wdi](https://brassbe1982.github.io/StratOrient/reference/fx_wdi.md)
for those years; it is kept so that replications use exactly the
original inputs.

## Usage

``` r
fx_gem_legacy
```

## Format

A data frame with columns `CNTname`, `iso3`, `fx_2017`, `fx_2018`,
`fx_2019` (local currency per US dollar) and `note`.

## Source

WDI `PA.NUS.FCRF`; Lebanon at the official peg of 1507.5; West Bank and
Gaza treated as US dollars.
