# Replicate one of the eight ECA-MENA strategy-index studies

Reads the three 2019-2020 extracts, applies the study's specification
([`so_legacy_index()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md))
and runs
[`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md)
with the study's settings; optionally writes all tables with
[`so_write_tables()`](https://brassbe1982.github.io/StratOrient/reference/so_write_tables.md).

## Usage

``` r
so_replicate_legacy(index, data_dir, out_dir = NULL, causal = TRUE, ...)
```

## Arguments

- index:

  Study code, see
  [`so_legacy_index()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md).

- data_dir:

  Folder with the three `WBES_ECA_MENA_datF*.csv` extracts.

- out_dir:

  Optional folder for the tables.

- causal:

  Run the causal estimators (a few minutes). Default `TRUE`.

- ...:

  Passed to
  [`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md).

## Value

The
[`so_pipeline()`](https://brassbe1982.github.io/StratOrient/reference/so_pipeline.md)
result, invisibly when `out_dir` is given.

## Examples

``` r
if (FALSE) { # \dontrun{
res <- so_replicate_legacy("FIVI", "path/to/Before_upgraded-Full_Length",
                           out_dir = "FIVI_tables")
res$dominance$mds
} # }
```
