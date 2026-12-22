# StratOrient: configurational analysis of firm strategic orientation

Tools to define firm strategic-orientation indices from binary survey
items, build their `2^K` configurations, and relate them to firm
performance outcomes, with a focus on the World Bank Enterprise Surveys
(WBES): the periodic Standardized Dataset and the 2019-2020 Europe,
Central Asia and MENA surveys with the Green Economy Module.

## Details

The framework builds on Niankara (2024), who studied how digital
strategy (website ownership) moderates the effect of international
quality certification on sales with a bivariate copula regression of
121,429 WBES firms, *Journal of Open Innovation: Technology, Market, and
Complexity* 10(3), 100354,
[doi:10.1016/j.joitmc.2024.100354](https://doi.org/10.1016/j.joitmc.2024.100354)
; and on Niankara et al. (2025),
[doi:10.1109/GCET68529.2025.11450624](https://doi.org/10.1109/GCET68529.2025.11450624)
.

## Research programme and funding

The package brings together the research works of the *Strategic
Orientation Economics* programme sponsored by BRASS Digital Lab (LLC,
Burkina Faso):
<https://brassbe1982-bdlweb.share.connect.posit.cloud/research/#category=Strategic%20Orientation%20Economics>.
It replicates the programme's eight WBES strategy-index studies (see
[`so_legacy_indices()`](https://brassbe1982.github.io/StratOrient/reference/so_legacy_index.md))
and extends them to the Standardized Dataset (see
[`so_catalogue()`](https://brassbe1982.github.io/StratOrient/reference/so_catalogue_index.md)).

## Teaching

The package supports the doctoral course *Advanced Economics of
Strategy* (course 0501750, 3 credit hours, QFEmirates Level 8), College
of Business, Al Ain University:
<https://brassbe1982.github.io/teaching.html#doctoral-courses-qfemirates-level-8>.
The course's first analytics platform, *Advanced Economics of Strategy -
Analytics Platform v 4.0* (Shiny), covers the same eight strategy
indices:
<https://brassbe1982-econstrategydba.share.connect.posit.cloud/>. The
companion package 'StratOrientapp' will provide the platform on top of
'StratOrient', with maps drawn from public-domain Natural Earth
boundaries and copula models from the author's 'TriCopula' package.

## Data acknowledgment

Source: World Bank Enterprise Surveys,
<https://www.enterprisesurveys.org/en/enterprisesurveys>. No WBES
microdata are distributed with the package.

## See also

Useful links:

- <https://github.com/brassbe1982/StratOrient>

- <https://brassbe1982-bdlweb.share.connect.posit.cloud/research/>

- <https://brassbe1982.github.io/teaching.html>

- <https://brassbe1982-econstrategydba.share.connect.posit.cloud/>

- Report bugs at <https://github.com/brassbe1982/StratOrient/issues>

## Author

**Maintainer**: Ibrahim Niankara <Ibrahim.niankara@aau.ac.ae>
([ORCID](https://orcid.org/0000-0001-7049-0859))

Authors:

- Ibrahim Niankara <Ibrahim.niankara@aau.ac.ae>
  ([ORCID](https://orcid.org/0000-0001-7049-0859))

Other contributors:

- BRASS Digital Lab (LLC registered in Burkina Faso, RCCM
  BF-OUA-01-2026-B13-02466;
  https://brassbe1982-bdlweb.share.connect.posit.cloud/) \[funder\]
