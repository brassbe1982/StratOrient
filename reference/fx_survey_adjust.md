# Survey-level currency corrections

Corrections found by auditing WBES sales against exchange rates (median
US dollar sales by survey, sales and labour cost per employee, and the
ratio of past to current sales):

- redenominations whose history WDI back-converts (Belarus 2008 and
  2013, Ghana 2007, Zambia 2007 and 2013, Sierra Leone 2009 and 2017,
  Mauritania 2006 and 2014, Venezuela 2006): values are divided by the
  redenomination factor;

- surveys recorded in US dollars (Liberia 2017 and 2025, Zimbabwe 2025,
  Somalia 2025);

- units that cannot be established (Cambodia 2013, mixed units;
  Madagascar 2022, levels only), and past sales that are inconsistent
  with current sales (Zimbabwe 2011, Angola 2010): set to `NA`.

## Usage

``` r
fx_survey_adjust
```

## Format

A data frame with columns `iso3`, `year` (survey year), `items`
(`"monetary"` or a single item), `action` (`divide`, `usd`, `exclude`),
`factor`, `reason`, `evidence`, `confidence`, `levels_only` (the
exclusion does not apply to unit-free growth rates), `hypothesis_action`
and `hypothesis_factor`.

## Source

Built by `data-raw/fx_survey_adjust.R` from the audit in the project
folder `05_Data-and-results/scripts/fx_audit.R`.

## Details

For Madagascar 2022 the World Bank metadata give the currency as
Malagasy ariary; the leading hypothesis is that values are in thousands
of ariary. It is recorded in `hypothesis_action`/`hypothesis_factor` and
applied only with `wbes_to_usd(..., hypotheses = TRUE)`, for sensitivity
analysis.
