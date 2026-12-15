
<!-- README.md is generated from README.Rmd. Please edit that file -->

# DATRASextra <img src='man/figures/logo.png' align="right" height="139" />

<!-- badges: start -->

[![R-CMD-check](https://github.com/tokami/DATRASextra/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/tokami/DATRASextra/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/tokami/DATRASextra/actions/workflows/pkgdown.yaml/badge.svg)](https://tokami.github.io/DATRASextra/)
[![GitHub
version](https://img.shields.io/github/r-package/v/tokami/DATRASextra?label=GitHub)](https://github.com/tokami/DATRASextra)
[![DOI](https://img.shields.io/badge/DOI-10.1016%2Fj.softx.2026.103108-blue)](https://doi.org/10.1016/j.softx.2026.103108)
[![License: GPL
v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Codecov test
coverage](https://codecov.io/gh/tokami/DATRASextra/graph/badge.svg)](https://app.codecov.io/gh/tokami/DATRASextra)
<!-- badges: end -->

Makes working with ICES **DATRAS** **extra** easy!

**DATRASextra** is an R package that extends the functionality of the
[ICES DATRAS
database](https://www.ices.dk/data/data-portals/pages/datras.aspx) and
the [DTU Aqua *DATRAS* R package](https://github.com/DTUAqua/DATRAS),
providing practical tools for downloading, cleaning, standardising,
analysing, and visualising bottom-trawl survey data.

Key features include:

- Streamlined workflows for downloading, cleaning, and preparing DATRAS
  data
- Calculation and visualisation of swept area, catch rates, biomass, and
  numbers-at-length for custom length classes
- Support for reproducing key components of the FishGlob data-processing
  workflow
- Tools for species harmonisation, taxonomic standardisation, and
  exploratory diagnostics

# Installation

*DATRASextra* can be installed from GitHub:

``` r
## Install the package
remotes::install_github("tokami/DATRASextra")
```

Or the development version:

``` r
## Install the package
remotes::install_github("tokami/DATRASextra", ref = "dev")
```

Note that if you want to install vignettes locally, you have to use an
extra argument:

``` r
## Install the package with vignettes
remotes::install_github("tokami/DATRASextra", build_vignettes = TRUE)
```

# Getting started

A minimal end-to-end example using the bundled `dab` dataset (common
dab, *Limanda limanda*, from the North Sea IBTS survey, 2020-2023). No
download is required:

``` r
library(DATRASextra)

## Bundled example survey data
data("dab")

## Clean and harmonise the data, then derive total numbers per haul
dab <- clean_datras(dab)
dab <- add_total_numbers_by_haul(dab)

## Map haul-level catch rates in space
plot_datras_overview(dab, metric = "mean", value_var = "HaulN", transform = "sqrt")
```

<img src="man/figures/quickstart-map-1.png" alt="Map of common dab catch rates across North Sea IBTS haul locations" width="80%" />

The same workflow scales from this small example to the full database:
replace `data("dab")` with a call to `download_datras()` to pull data
directly from ICES DATRAS.

See the tutorial vignette for a complete walk-through: downloading data
from the DATRAS database, performing recommended quality checks and data
processing steps, and transforming survey observations into standardised
numbers and biomass by species, haul, and length class for use in
abundance and biomass index calculations.

The tutorial is available on the package website under **Articles →
Getting started**:
<https://tokami.github.io/DATRASextra/articles/datrasextra-tutorial.html>

If you installed the package with `build_vignettes = TRUE`, you can also
open the tutorial directly from R:

``` r
vignette("datrasextra-tutorial")
```

# Overview

*DATRASextra* provides a set of functions that guide you through a
typical workflow with the ICES DATRAS database: from discovering
available surveys, to downloading, cleaning, checking, and enriching the
data, to deriving standardised survey products and making quick plots.
The main user-facing functions are grouped below by workflow stage.

**Discover & access**

| Function                           | Description                                                    |
|------------------------------------|----------------------------------------------------------------|
| `list_surveys()`                   | List available surveys in the ICES DATRAS database.            |
| `download_datras()`                | Download the full or a filtered subset of the DATRAS database. |
| `read_datras()` / `write_datras()` | Read and write DATRAS exchange files.                          |

**Clean & prune**

| Function         | Description                                       |
|------------------|---------------------------------------------------|
| `clean_datras()` | Clean and harmonise DATRAS data.                  |
| `prune_datras()` | Reduce the data by removing or filtering records. |

**Derive haul-level variables**

| Function                      | Description                                      |
|-------------------------------|--------------------------------------------------|
| `add_swept_area()`            | Calculate swept area per haul by gear type.      |
| `add_numbers_at_length()`     | Numbers at custom length classes.                |
| `add_weight_at_length()`      | Weight at custom length classes.                 |
| `add_total_numbers_by_haul()` | Total numbers per haul.                          |
| `add_total_weight_by_haul()`  | Total weight (biomass) per haul.                 |
| `add_species_info()`          | Add taxonomic and species reference information. |

**Quality control**

| Function           | Description                                                 |
|--------------------|-------------------------------------------------------------|
| `check_lengths()`  | Check length information and flag suspicious distributions. |
| `check_weights()`  | Check weight information and length-weight consistency.     |
| `check_outliers()` | Flag (and optionally remove) hauls with extreme values.     |

**Analyse, visualise & export**

| Function                    | Description                                                              |
|-----------------------------|--------------------------------------------------------------------------|
| `calc_stratified_index()`   | Design-based stratified mean abundance/biomass indices.                  |
| `calc_spatial_indicators()` | Spatial distribution indicators.                                         |
| `plot_datras_overview()`    | Map haul locations and quantities (catch rates, species richness, etc.). |
| `plot_stratified_index()`   | Plot stratified survey indices.                                          |
| `as_table()`                | Standardised long-format haul x species x length records.                |
| `as_fishglob()`             | FishGlob-compatible output format.                                       |

For the complete list of exported functions, see the package reference
index: <https://tokami.github.io/DATRASextra/reference/>

# Getting help

All functions in *DATRASextra* are documented and include examples. Help
pages can be accessed using `help()` or `?`, for example:

``` r
?check_lengths
```

Additional tutorials and worked examples are available on the package
website, demonstrating common workflows and applications of DATRAS
survey data: <https://tokami.github.io/DATRASextra/>

If your question is not answered by the package documentation or the
`pkgdown` site, you are welcome to contact the maintainer, [Tobias
Mildenberger](mailto:t.k.mildenberger@gmail.com). If you find a bug or
would like to request a feature, please open an issue on GitHub with:
<https://github.com/tokami/DATRASextra/issues/new/choose>

# Citation

If you use *DATRASextra* in your work, please cite:

Mildenberger, T. K., Maioli, F., & Berg, C. W. (2026). DATRASextra: An R
package for streamlined workflows with ICES DATRAS bottom-trawl survey
data. *SoftwareX*, 36, 103108.
<https://doi.org/10.1016/j.softx.2026.103108>

``` bibtex
@Article{DATRASextra,
  title = {DATRASextra: An R package for streamlined workflows with ICES DATRAS bottom-trawl survey data},
  author = {Tobias K. Mildenberger and Federico Maioli and Casper W. Berg},
  journal = {SoftwareX},
  year = {2026},
  volume = {36},
  pages = {103108},
  doi = {10.1016/j.softx.2026.103108},
}
```

You can also get the citation in R with:

``` r
citation("DATRASextra")
```

# Related software

*DATRASextra* was originally developed to extend the functionality of
the R package *DATRAS*, which provides tools for accessing and working
with ICES DATRAS survey data. While *DATRASextra* continues to build on
some of this functionality, it has evolved into a broader framework for
downloading, managing, processing, and analysing DATRAS data, with an
increasing share of functionality implemented directly within the
package.

The download route through the ICES DATRAS Download API
(`download_datras(method = "api")`) was modelled on the R package
*icesDatras* (Millar et al.), which is maintained by ICES and provides a
direct interface to the DATRAS database. The mapping from the API field
names to the DATRAS exchange names was built from
`icesDatras::getDatrasFieldList()`. *DATRASextra* reimplements the
download rather than calling *icesDatras*, so that every column is read
as text and the downloaded files can be archived and verified.

For other regions, the
[*surveyjoin*](https://github.com/DFO-NOAA-Pacific/surveyjoin) package
provides standardised access to multiple scientific bottom-trawl surveys
in the Northeast Pacific, with similar goals of harmonising survey data
across sources.

# Funding

The development of *DATRASextra* was funded by the European Maritime and
Fisheries Fund (EMFF) through the project: *FISHMAP - FISH distribution
and its role in fisheries Management Advice and marine spatial Planning*
(EFMVB-23-0031), which is co-financed by the EU through the Danish
Maritime, Fisheries and Aquaculture Fund.

------------------------------------------------------------------------

<figure>
<img src="man/figures/EN_Co-fundedbytheEU_RGB_POS.png" width="250"
alt="Logo: Co-funded by the EU" />
<figcaption aria-hidden="true">Logo: Co-funded by the EU</figcaption>
</figure>
