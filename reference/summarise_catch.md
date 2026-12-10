# Positive hauls and mean catch by group and length class

Summarises the hauls by groups such as year, survey or quarter: the
number of hauls, the number and percentage of hauls that caught the
species, and the mean catch (per unit of effort with `offset`, i.e. the
nominal catch rate), for each length class of
[`add_total_numbers_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_numbers_by_haul.md)
or
[`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md)
and for all length classes together.

## Usage

``` r
summarise_catch(x, by = "Year", var = "HaulN", offset = NULL)
```

## Arguments

- x:

  A `datras_raw` object or a data frame of hauls (e.g. its `HH`).

- by:

  Names of the columns to group by, e.g. `"Year"` (default) or
  `c("Year", "Survey")`. `NULL` for all hauls together.

- var:

  Name of the catch column, `"HaulN"` (default) or `"HaulWgt"`, as in
  [`get_haul_catch()`](https://tokami.github.io/DATRASextra/reference/get_haul_catch.md).

- offset:

  Optional name of a column of effort, e.g. `"SweptArea_median"` from
  [`add_swept_area()`](https://tokami.github.io/DATRASextra/reference/add_swept_area.md);
  `mean` is then the mean catch per unit of effort. Hauls with missing
  or zero effort are left out of `mean`.

## Value

A data frame with the columns of `by`, `length_class` (a factor: the
length classes of `var` and `"all"`), `hauls`, `positive`,
`pct_positive` and `mean`, with one row per group and length class.
[`stats::xtabs()`](https://rdrr.io/r/stats/xtabs.html) gives a table of
one of them, e.g. `xtabs(positive ~ Year + length_class, s)`.

## See also

[`get_haul_catch()`](https://tokami.github.io/DATRASextra/reference/get_haul_catch.md),
[`calc_stratified_index()`](https://tokami.github.io/DATRASextra/reference/calc_stratified_index.md)

## Examples

``` r
x <- add_total_numbers_by_haul(dab, length_cuts = c(0, 20, Inf))
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
s <- summarise_catch(x, by = "Year")
head(s)
#>   Year length_class hauls positive pct_positive      mean
#> 1 2020       (0-20]   695      571     82.15827 319.61439
#> 2 2020     (20-Inf]   695      550     79.13669  75.29353
#> 3 2020          all   695      585     84.17266 394.90791
#> 4 2021       (0-20]   723      607     83.95574 284.11618
#> 5 2021     (20-Inf]   723      578     79.94467  57.68465
#> 6 2021          all   723      629     86.99862 341.80083
xtabs(pct_positive ~ Year + length_class, s)
#>       length_class
#> Year     (0-20] (20-Inf]      all
#>   2020 82.15827 79.13669 84.17266
#>   2021 83.95574 79.94467 86.99862
#>   2022 82.42321 76.10922 84.30034
#>   2023 82.46951 76.67683 84.60366

## nominal catch rate (numbers per km2) by year and quarter
x <- add_swept_area(x)
#> Swept-area missingness and imputation by survey and gear:
#>   survey gear n_records n_imputed prop_imputed n_NA prop_NA
#>  NS-IBTS  GOV      2660       812        0.305    0       0
s <- summarise_catch(x, by = c("Year", "Quarter"), offset = "SweptArea_median")
xtabs(mean ~ Year + Quarter, s[s$length_class == "all", ])
#>       Quarter
#> Year          1        3
#>   2020 4514.534 6833.990
#>   2021 2762.126 7216.056
#>   2022 4432.114 7211.587
#>   2023 4540.378 6278.619
```
