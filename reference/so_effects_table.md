# Tables of configuration effects for reports

`so_effects_table()` stacks one or more effect fits
([`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md),
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
or the `estimates` of
[`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md))
into one table, with confidence limits and significance stars, either
long (one row per fit, arm and outcome) or wide (one formatted cell
`"estimate stars (SE)"` per fit, the layout of the published tables).
`so_export_table()` writes a table to a file whose format follows the
extension: `.csv`, `.tex` (a LaTeX `tabular`), `.md` (Markdown),
`.html`, or `.docx` (with 'flextable' and 'officer').

## Usage

``` r
so_effects_table(
  ...,
  se = c("SE_cluster", "SE_design", "SE"),
  level = 0.95,
  wide = FALSE,
  digits = 3L
)

so_export_table(x, file, caption = NULL, note = .table_note(x), digits = 3L)
```

## Arguments

- ...:

  Named fits (the names label the columns of the wide table), or one
  named list of fits.

- se:

  Standard error used for the limits and stars: `"SE_cluster"`
  (cluster-robust, see
  [`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md)),
  `"SE_design"` (includes the Kish design effect of the weights) or
  `"SE"`. By default each fit uses `SE_cluster` when it has one and
  `SE_design` otherwise. When `"SE_cluster"` is requested for a fit
  without clusters, `SE_design` is used with a warning. For a bootstrap
  result the bootstrap standard error is always used.

- level:

  Confidence level. Default 0.95.

- wide:

  Return the wide, formatted table? Default `FALSE`.

- digits:

  Digits of the formatted cells. Default 3.

- x:

  A data frame (for example from `so_effects_table()`).

- file:

  Output file; its extension sets the format.

- caption:

  Optional caption (LaTeX, HTML, Markdown and Word).

- note:

  Optional note printed under the table (`NULL` for none). Default: for
  a table from `so_effects_table()`, a sentence naming the standard
  errors shown in parentheses (for example "Standard errors in
  parentheses: cluster-robust, clustered by survey."), followed by the
  significance legend.

## Value

`so_effects_table()`: a data frame. Long: `fit`, `outcome`, `target`
(configuration), `estimate`, `SE`, `lower`, `upper`, `stars`, `n`,
`se_type` (the standard error used). Wide: `outcome`, `target` and one
character column per fit. Both carry the attributes `se_type` (by fit)
and `cluster` (cluster column by fit, for fits with `SE_cluster`), which
`so_export_table()` uses for its default note.

`so_export_table()`: the file path, invisibly.

## Examples

``` r
s <- so_sim(n = 2000, seed = 4)
spec <- attr(s, "spec")
dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
so_effects_table(DR = dr, Joint = jt, wide = TRUE)
#>   outcome target               DR            Joint
#> 1       y  0_0_1    0.142 (0.127)    0.201 (0.123)
#> 2       y  0_1_0    0.022 (0.128)    0.071 (0.155)
#> 3       y  0_1_1 0.378*** (0.142) 0.475*** (0.171)
#> 4       y  1_0_0 0.390*** (0.126) 0.405*** (0.136)
#> 5       y  1_0_1 0.529*** (0.136)    0.090 (0.188)
#> 6       y  1_1_0 0.396*** (0.126) 0.456*** (0.149)
#> 7       y  1_1_1 0.875*** (0.116) 0.862*** (0.106)
f <- tempfile(fileext = ".tex")
so_export_table(so_effects_table(DR = dr, Joint = jt, wide = TRUE), f,
                caption = "Configuration effects")
cat(readLines(f), sep = "\n")
#> \begin{table}[htbp]
#> \centering
#> \caption{Configuration effects}
#> \begin{tabular}{llcc}
#> \hline
#> outcome & target & DR & Joint \\
#> \hline
#> y & 0\_0\_1 & 0.142 (0.127) & 0.201 (0.123) \\
#> y & 0\_1\_0 & 0.022 (0.128) & 0.071 (0.155) \\
#> y & 0\_1\_1 & 0.378*** (0.142) & 0.475*** (0.171) \\
#> y & 1\_0\_0 & 0.390*** (0.126) & 0.405*** (0.136) \\
#> y & 1\_0\_1 & 0.529*** (0.136) & 0.090 (0.188) \\
#> y & 1\_1\_0 & 0.396*** (0.126) & 0.456*** (0.149) \\
#> y & 1\_1\_1 & 0.875*** (0.116) & 0.862*** (0.106) \\
#> \hline
#> \end{tabular}
#> \par\smallskip{\footnotesize Standard errors in parentheses: design-based (linearisation, with the design effect of the weights). * p < 0.10, ** p < 0.05, *** p < 0.01.}
#> \end{table}
```
