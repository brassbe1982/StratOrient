# WBES Standardized Dataset items

One row per item of the World Bank Enterprise Surveys Standardized
Dataset (version of 28 July 2026), with the label from the survey file.
Metadata only; no firm data.

## Usage

``` r
wbes_items
```

## Format

A data frame with columns:

- item:

  Raw item code, for example `"k6"`.

- label:

  Question label.

- module:

  Questionnaire module (from the code prefix).

- type:

  `binary_1yes_2no`, `binary_01`, `categorical`, `numeric`, `text` or
  `empty`.

- share_asked_all:

  Share of all firms with a non-missing answer.

## Source

World Bank Enterprise Surveys,
<https://www.enterprisesurveys.org/en/enterprisesurveys>; built by
`data-raw/wbes_metadata.R`.
