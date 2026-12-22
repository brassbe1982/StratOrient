# Exchange rates, PPP factors and GDP deflators for WBES economies

Official exchange rate (local currency per US dollar, period average;
WDI `PA.NUS.FCRF`), PPP conversion factor (`PA.NUS.PPP`) and GDP
deflator (`NY.GDP.DEFL.ZS`) for the 181 WBES economies, 2004-2025,
downloaded from the World Development Indicators on 29 November 2026.

## Usage

``` r
fx_wdi
```

## Format

A data frame with columns `iso3`, `year`, `fx`, `ppp`, `gdp_deflator`,
`source` and `quality` (`wdi`, `override`, or the quality class of a
supplementary rate).

## Source

World Bank, World Development Indicators, through 'WDI'; built by
`data-raw/fx_wdi.R` (the raw download is archived with the project).

## Details

Documented overrides (`source` starts with "override"):

- West Bank and Gaza: no WDI rate; values are treated as US dollars (as
  in the 2019-2020 ECA-MENA studies);

- Zimbabwe 2009-2018: multi-currency (US dollar) regime, rate 1;

- Turkmenistan from 2015: official peg of 3.50 manat per US dollar.

Rates WDI does not provide are completed from
[fx_supplement](https://brassbe1982.github.io/StratOrient/reference/fx_supplement.md)
(`source` starts with "supplement"): Taiwan 2023-2024, Uzbekistan 2007,
2008 and 2012, and 2024 for Afghanistan, Guinea, Mauritania, Malawi and
Somalia. WDI back-converts the history of some redenominated currencies;
the affected surveys are corrected through
[fx_survey_adjust](https://brassbe1982.github.io/StratOrient/reference/fx_survey_adjust.md).
