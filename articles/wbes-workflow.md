# Working with the WBES Standardized Dataset

The World Bank Enterprise Surveys (WBES) Standardized Dataset pools
hundreds of country surveys (the package’s survey table covers 471
surveys in 181 economies). Pooling them raises four problems that
StratOrient handles explicitly:

1.  **Items not asked.** Not every questionnaire asks every item. In
    treated extracts, items that were not asked are often stored as
    “No”, which makes firms look as if they had not adopted a practice.
2.  **Imputed values.** Refusals and “don’t know” answers are sometimes
    filled in, for example with one median pooled across currencies.
3.  **Currencies.** Sales are in local currency units and must be
    converted to US dollars at the exchange rate of each firm’s fiscal
    year.
4.  **Weights.** Survey weights sum to each country’s population of
    firms, so a pooled analysis is dominated by large economies unless
    the weights are rescaled.

The runnable code below uses the simulated `wbes_example`. The WBES
microdata are licensed by the World Bank and must be obtained from
<https://www.enterprisesurveys.org/en/enterprisesurveys>; they are never
distributed with the package.

``` r

library(StratOrient)
```

## 1. Read and prepare

[`wbes_read_standardized()`](https://brassbe1982.github.io/StratOrient/reference/wbes_read_standardized.md)
reads a CSV, Stata or R file and adds `iso3`, `year` and a survey key
(ISO3 plus year), which link each firm to the package’s reference
tables.

``` r

cd <- wbes_read_standardized("path/to/standardized_dataset.csv")
```

``` r

head(wbes_example[, c("CNTname", "iso3", "year", "survey")])
#>   CNTname iso3 year   survey
#> 1   Kenya  KEN 2013 KEN_2013
#> 2   Kenya  KEN 2013 KEN_2013
#> 3   Kenya  KEN 2013 KEN_2013
#> 4   Kenya  KEN 2013 KEN_2013
#> 5   Kenya  KEN 2013 KEN_2013
#> 6   Kenya  KEN 2013 KEN_2013
```

## 2. Items not asked

`wbes_availability` records, for every survey, whether each item was
asked.
[`wbes_mask_not_asked()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
sets values of items not asked to `NA`, and
[`wbes_coverage()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_not_asked.md)
shows coverage across surveys.

``` r

wbes_asked("ge7", iso3 = "KEN", year = c(2018, 2025))
#> [1] FALSE  TRUE
head(wbes_coverage(c("k6", "k7", "k8", "r2", "ge7")))
#>   item                                                                    label
#> 1   k6          Does This Establishment Have A Checking And\\Or Saving Account?
#> 2   k7        At This Time, Does This Establishment Have An Overdraft Facility?
#> 3   k8 Establishment Has A Line Of Credit Or Loan From A Financial Institution?
#> 4   r2    Did This Establishment Monitor Any Production Performance Indicators?
#> 5  ge7          Over the last 3 years, establishment monitor its CO2 emissions?
#>   surveys_asked surveys share_surveys firms_asked economies first_year
#> 1           469     471         0.996      289823       181       2006
#> 2           411     471         0.873      248745       168       2006
#> 3           470     471         0.998      290810       181       2006
#> 4           142     471         0.301      115407       107       2018
#> 5           160     471         0.340       96162       160       2021
#>   last_year
#> 1      2026
#> 2      2025
#> 3      2026
#> 4      2026
#> 5      2026
d <- wbes_mask_not_asked(wbes_example, vars = c("PerfIndMonitorg", "C02Monitoring"))
#> Masked values of items not asked in a survey (set to NA):
#>   PerfIndMonitorg                  1600 values in    8 surveys
#>   C02Monitoring                    1800 values in    9 surveys
attr(d, "mask_report")
#>          variable source_items n_masked surveys_masked
#> 1 PerfIndMonitorg           r2     1600              8
#> 2   C02Monitoring          ge7     1800              9
```

When the raw (untreated) file is available,
[`wbes_mask_imputed()`](https://brassbe1982.github.io/StratOrient/reference/wbes_mask_imputed.md)
restores the missing values of refusals and “don’t know” answers, and
[`wbes_join_raw()`](https://brassbe1982.github.io/StratOrient/reference/wbes_join_raw.md)
adds raw items (for example `k8`, the loan item) to a treated extract.

## 3. Currency conversion and outcomes

[`wbes_to_usd()`](https://brassbe1982.github.io/StratOrient/reference/wbes_to_usd.md)
converts local-currency values using World Bank WDI rates (`fx_wdi`), a
supplement for surveys that WDI lacks (`fx_supplement`) and survey-level
corrections (`fx_survey_adjust`), and logs every conversion.

``` r

u <- wbes_to_usd(wbes_example, vars = c("Sales", "Sales3"))
head(attr(u, "fx_log"))
#>     survey variable fiscal_year         fx divide_by recorded_usd excluded
#> 1 KEN_2013    Sales        2012  84.529602         1        FALSE    FALSE
#> 2 KEN_2018    Sales        2017 103.410005         1        FALSE    FALSE
#> 3 IND_2014    Sales        2013  58.597845         1        FALSE    FALSE
#> 4 IND_2022    Sales        2021  73.918013         1        FALSE    FALSE
#> 5 BRA_2009    Sales        2008   1.833767         1        FALSE    FALSE
#> 6 TUR_2019    Sales        2018   4.828370         1        FALSE    FALSE
#>   share_own_fy
#> 1            0
#> 2            0
#> 3            0
#> 4            0
#> 5            0
#> 6            0
```

[`wbes_outcomes()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md)
builds the standard performance outcomes (log real sales in US dollars,
real sales growth, labour productivity, employment growth, capacity
utilisation), and
[`wbes_controls()`](https://brassbe1982.github.io/StratOrient/reference/wbes_outcomes.md)
the standard controls.

``` r

o <- wbes_controls(wbes_outcomes(wbes_example))
summary(o[, c("lnSales_usd", "sales_growth", "emp_growth")])
#>   lnSales_usd     sales_growth        emp_growth      
#>  Min.   :10.26   Min.   :-0.43211   Min.   :-0.26113  
#>  1st Qu.:13.15   1st Qu.:-0.05151   1st Qu.:-0.04451  
#>  Median :14.24   Median : 0.03441   Median : 0.00000  
#>  Mean   :14.44   Mean   : 0.03292   Mean   : 0.01526  
#>  3rd Qu.:15.61   3rd Qu.: 0.11777   3rd Qu.: 0.07438  
#>  Max.   :19.92   Max.   : 0.42617   Max.   : 0.30543
```

## 4. One call: the analysis sample

[`wbes_analysis_sample()`](https://brassbe1982.github.io/StratOrient/reference/wbes_analysis_sample.md)
runs all the steps (masking, raw joins, currency, outcomes, controls)
and adds the weight `w`. By default `w` gives every country the same
total weight, so that pooled estimates are not driven by the largest
economies.

``` r

a <- wbes_analysis_sample(wbes_example, verbose = FALSE)
summary(a[, c("lnSales_usd", "sales_growth", "w")])
#>   lnSales_usd     sales_growth            w           
#>  Min.   :10.26   Min.   :-0.26159   Min.   :0.004118  
#>  1st Qu.:13.15   1st Qu.:-0.05151   1st Qu.:0.348020  
#>  Median :14.24   Median : 0.03441   Median :0.715833  
#>  Mean   :14.44   Mean   : 0.03303   Mean   :1.000000  
#>  3rd Qu.:15.61   3rd Qu.: 0.11777   3rd Qu.:1.321447  
#>  Max.   :19.92   Max.   : 0.32099   Max.   :8.843688
```

With the real data, pass the raw file to restore imputed values and join
the raw items:

``` r

raw <- wbes_read_standardized("path/to/raw_file.rda", prepare = FALSE)
a <- wbes_analysis_sample(cd, raw = raw, join = c("k8", "wt"))
```

## 5. The index catalogue

[`so_catalogue()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)
lists ready-made indices for the Standardized Dataset, with the number
of surveys that asked all their items.

``` r

so_catalogue()[, c("index", "components", "surveys_all_asked", "first_year")]
#>    index                                                  components
#> 1  S-FIN   ACC=ChecAndORSavAccOwnshp; OVD=OverDraftFacility; LOAN=k8
#> 2  S-MKT                         CERT=iCert; WEB=web; EXP=exporter10
#> 3 S-TECH     RND=RnDSpendgly; FLT=ForgLicenTechUse; TRN=formTraining
#> 4  S-GOV                  AUD=extAudit; CERT=iCert; INC=incorporated
#> 5  S-MGT KPI=PerfIndMonitorg; TGT=xtionProvisTarg; BON=PerfBonusTarg
#> 6  S-GRN                       CO2=C02Monitoring; ENM=EnergMgtMeas3y
#>   surveys_all_asked first_year
#> 1               409       2006
#> 2               471       2006
#> 3               304       2006
#> 4               470       2006
#> 5               141       2018
#> 6               158       2021
spec <- so_catalogue_index("S-FIN")
dd <- so_build(a, spec)
head(so_trends(dd, spec, by = "wb_region"))
#>   wb_region configuration      label   n       share      wshare firms
#> 1       AFR         0_0_0       None  47 0.078333333 0.101711091   600
#> 2       AFR         0_0_1  LOAN only   9 0.015000000 0.012229723   600
#> 3       AFR         0_1_0   OVD only  18 0.030000000 0.033559984   600
#> 4       AFR         0_1_1 OVD + LOAN   5 0.008333333 0.005319083   600
#> 5       AFR         1_0_0   ACC only 182 0.303333333 0.339069501   600
#> 6       AFR         1_0_1 ACC + LOAN 109 0.181666667 0.166475557   600
```

## Practical notes

- **Year comparisons need within-economy contrasts.** The set of
  economies surveyed changes from year to year, so a pooled share by
  year mixes changes in practices with changes in which economies were
  surveyed.
- **Hypotheses about currency units** (for example a survey that reports
  sales in thousands) are applied only with
  `wbes_to_usd(..., hypotheses = TRUE)`; by default such surveys are
  left out of sales levels.
- **Placebo checks.**
  [`so_placebo()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md)
  re-estimates effects on a pre-determined variable (for example
  start-up size). A large “effect” there signals selection that the
  controls do not remove.
