# Read the 2019-2020 ECA-MENA samples of the legacy studies

Reads the three extracts (full sample, Europe, MENA and Central Asia),
converts sales to US dollars with the legacy exchange-rate table
([fx_gem_legacy](https://brassbe1982.github.io/StratOrient/reference/fx_gem_legacy.md))
and adds `lnSales`, as in the replication packages. With
`preprocess = TRUE` it also applies the rest of their `01_data_prep.R`:
revenue growth winsorised at the 1st/99th percentiles within each sample
(raw values kept in `RevGrwthRate3_raw`), the analysis weight `w`
(`wmedian` by default) and missing controls filled with the sample
median.

## Usage

``` r
so_gem_samples(dir, preprocess = TRUE, weight = "wmedian")
```

## Arguments

- dir:

  Folder with `WBES_ECA_MENA_datF.csv`, `..._Europe.csv` and
  `..._MENASIA.csv`.

- preprocess:

  Apply the legacy preprocessing. Default `TRUE`.

- weight:

  Weight column copied to `w`. Default `"wmedian"`.

## Value

A named list of three data frames (`Full`, `Europe`, `MENA & CA`), each
with `firm_id`, `Sales_LCU`, `fx_rate`, `SalesUSD` and `lnSales` (and,
with `preprocess = TRUE`, `RevGrwthRate3_raw` and `w`; attribute
`"winsor"`).

## Examples

``` r
if (FALSE) { # \dontrun{
s <- so_gem_samples("path/to/Before_upgraded-Full_Length")
sapply(s, nrow)
} # }
```
