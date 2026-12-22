# Continuous scores and typologies of an orientation index

`so_score()` summarises the components of an index in one number per
firm; `so_typology()` groups firms into orientation types with k-means,
with types ordered and labelled by adoption so that results are
reproducible. `so_typology()` returns `NA` for firms with a missing
component.

## Usage

``` r
so_score(
  data,
  spec,
  method = c("count", "share", "normalized", "entropy", "pca"),
  weights = NULL
)

so_typology(data, spec, k = 4L)
```

## Arguments

- data:

  A data frame with the component columns (after
  [`so_build()`](https://brassbe1982.github.io/StratOrient/reference/so_build.md)
  for `source = "code_digits"` indices).

- spec:

  An
  [`so_index()`](https://brassbe1982.github.io/StratOrient/reference/so_index.md)
  specification.

- method:

  `"count"` (number of components adopted), `"share"` (count / K),
  `"normalized"` (count standardised to mean 0 and SD 1 over the data,
  the form of the `DSI` index in `ComprehData5`), `"entropy"`
  (components weighted by 1 minus their binary Shannon entropy, so rarer
  practices weigh more) or `"pca"` (first principal component of the
  standardised components, signed to increase with the count).

- weights:

  Optional weight column for the moments used by `"normalized"`,
  `"entropy"` and `"pca"`.

- k:

  Number of types. Default 4.

## Value

`so_score()`: numeric vector with attribute `"weights"` for `"entropy"`
and `"pca"` (component weights or loadings).

`so_typology()`: a factor of types `T1` (lowest adoption) to `Tk`, with
attribute `"profile"` (adoption rates of each component and size by
type).

## Details

`so_typology()` needs no random numbers: k-means starts from the `k`
most frequent distinct component patterns, so results do not depend on a
seed (the `digital_cluster` typology of `ComprehData5` depended on
`set.seed(123)` and on the order of its clusters).

## Examples

``` r
spec <- so_index("TECH", c(RND = "RnDSpendgly", FLT = "ForgLicenTechUse",
                           TRN = "formTraining"))
summary(so_score(wbes_example, spec, "entropy"))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#> 0.00000 0.00000 0.07361 0.18347 0.41101 1.00000 
ty <- so_typology(wbes_example, spec, k = 3)
attr(ty, "profile")
#>   type    n   RND   FLT TRN
#> 1   T1 1291 0.000 0.119   0
#> 3   T2  236 1.000 0.169   0
#> 2   T3  873 0.246 0.203   1
```
