# Add survey identifiers to WBES data

Maps the country names used in WBES files to ISO3 codes (five economies
appear under two spellings in the Standardized Dataset), and adds the
survey key `survey` (`"ISO3_YEAR"`) and the WBES region.

## Usage

``` r
wbes_prepare(data, country = "CNTname", year = "year")
```

## Arguments

- data:

  A data frame with a country-name column and a survey-year column.

- country:

  Name of the country column. Default `"CNTname"`.

- year:

  Name of the survey-year column. Default `"year"`.

## Value

`data` with integer `year` and the columns `iso3`, `survey` and
`wb_region` (AFR, EAP, ECA, LAC, MNA, SAR or NA for North America).

## Examples

``` r
d <- data.frame(CNTname = c("Saudi Arabia", "SaudiArabia", "Kenya"),
                year = c(2022, 2022, 2018))
wbes_prepare(d)
#>        CNTname year iso3   survey wb_region
#> 1 Saudi Arabia 2022  SAU SAU_2022       MNA
#> 2  SaudiArabia 2022  SAU SAU_2022       MNA
#> 3        Kenya 2018  KEN KEN_2018       AFR
```
