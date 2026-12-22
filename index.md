# StratOrient

Configurational analysis of firm strategic orientation and performance,
with a focus on the World Bank Enterprise Surveys (WBES).

`StratOrient` turns K binary strategy items into an orientation index
with `2^K` configurations (coded `1_0_1`). It then compares the
configurations on performance outcomes using:

- weighted means and multidimensional dominance analysis;
- cross-fitted doubly robust and double machine learning estimates of
  configuration effects;
- complementarity contrasts and sensitivity analysis.

It supports both the WBES Standardized Dataset (471 surveys, 181
economies, 2006–2026) and the 2019–2020 ECA–MENA surveys with the Green
Economy Module.

Start with
[`vignette("StratOrient")`](https://brassbe1982.github.io/StratOrient/articles/StratOrient.md).
The documentation is at <https://brassbe1982.github.io/StratOrient/>,
and `NEWS.md` lists what each release contains.

## Research programme and teaching

- **Research.** The package brings together the research works of the
  *Strategic Orientation Economics* programme sponsored by [BRASS
  Digital
  Lab](https://brassbe1982-bdlweb.share.connect.posit.cloud/research/#category=Strategic%20Orientation%20Economics).
  It replicates the programme’s eight WBES strategy-index studies
  ([`so_legacy_indices()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md))
  and extends the framework to the periodic Standardized Dataset
  ([`so_catalogue()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)).
- **Teaching.** It supports the doctoral course [*Advanced Economics of
  Strategy*](https://brassbe1982.github.io/teaching.html#doctoral-courses-qfemirates-level-8)
  (0501750, QFEmirates Level 8), College of Business, Al Ain University.
- **Platform.** The course’s first deployed platform is [*Advanced
  Economics of Strategy – Analytics Platform v
  4.0*](https://brassbe1982-econstrategydba.share.connect.posit.cloud/).
  The companion package
  [`StratOrientapp`](https://github.com/brassbe1982/StratOrientapp) is a
  Shiny platform built on top of `StratOrient`, with maps from
  public-domain [Natural Earth](https://www.naturalearthdata.com)
  boundaries and copula models from
  [TriCopula](https://github.com/brassbe1982/TriCopula).

## Installation

``` r

# Development version from GitHub
# install.packages("pak")
pak::pak("brassbe1982/StratOrient")
```

## A first look

``` r

library(StratOrient)
so_legacy_index("FIVI")                       # an original specification
spec <- so_catalogue_index("S-MGT")           # management practices, Standardized Dataset
d <- wbes_outcomes(wbes_example)              # simulated data in the ComprehData5 layout
d <- so_build(d, spec)                        # NA where the items were not asked
so_cells(d, spec, by = "wb_region", small = 30)
```

## Data

No WBES microdata are included. The data are available from
<https://www.enterprisesurveys.org/en/enterprisesurveys>; please cite
them as “Source: World Bank Enterprise Surveys,
<http://www.enterprisesurveys.org>”.

## Citation

`citation("StratOrient")`. The framework builds on:

- Niankara, I. (2024). Evaluating the influence of digital strategy on
  the interplay between quality certification and sales performance
  using data science and machine learning algorithms. *Journal of Open
  Innovation: Technology, Market, and Complexity*, 10(3), 100354.
  <https://doi.org/10.1016/j.joitmc.2024.100354>
- Niankara, I., et al. (2025). GCET 2025, IEEE.
  <https://doi.org/10.1109/GCET68529.2025.11450624>

## Author and funding

Ibrahim Niankara (author, maintainer), College of Business, Al Ain
University. Funded by BRASS Digital Lab, LLC (Burkina Faso). License:
MIT.
