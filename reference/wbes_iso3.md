# Convert WBES country names to ISO3 codes

Convert WBES country names to ISO3 codes

## Usage

``` r
wbes_iso3(x)
```

## Arguments

- x:

  Character vector of country names as spelled in WBES files.

## Value

Character vector of ISO3 codes. Names not in
[wbes_countries](https://brassbe1982.github.io/StratOrient/reference/wbes_countries.md)
are matched with 'countrycode' when it is installed; otherwise an error
lists them.

## Examples

``` r
wbes_iso3(c("Kosovo", "West Bank And Gaza", "DominicanRepublic"))
#> [1] "XKX" "PSE" "DOM"
```
