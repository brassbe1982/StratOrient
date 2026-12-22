# Configuration codes of a K-component index

Configuration codes of a K-component index

## Usage

``` r
so_configurations(K)
```

## Arguments

- K:

  Number of components.

## Value

Character vector of the `2^K` codes in standard order (binary counting,
first component = leftmost bit).

## Examples

``` r
so_configurations(2)
#> [1] "0_0" "0_1" "1_0" "1_1"
```
