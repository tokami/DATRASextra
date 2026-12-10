# Table of an abundance index, e.g. for SPiCT

Turns a model-based index from `surveyIndex::getSurveyIdx()` or a
design-based index from
[`calc_stratified_index()`](https://tokami.github.io/DATRASextra/reference/calc_stratified_index.md)
into a data frame with one row per year (and group), with the standard
deviation of the log index and the time of the survey, as used by
surplus production models such as SPiCT.

## Usage

``` r
as_index_table(index, quarter = NULL, time_of_year = NULL)
```

## Arguments

- index:

  A `surveyIdx` object, or a data frame from
  [`calc_stratified_index()`](https://tokami.github.io/DATRASextra/reference/calc_stratified_index.md).

- quarter:

  Optional quarter of the survey. The time is then the middle of the
  quarter, e.g. 2020.125 for quarter 1 of 2020. If `NULL` and the index
  has a column `Quarter` (from `by = c("Year", "Quarter")`), the time is
  the middle of the quarter of each row.

- time_of_year:

  Optional time of the survey as a fraction of the year, e.g. 0.125.
  Overrides `quarter`.

## Value

A data frame with the columns `year`, `group` (the age group or length
class of a `surveyIdx` object, the group of a stratified index), the
other `by` columns of a stratified index (e.g. `Quarter`), `index`,
`lo`, `up`, `sd_log` and, when `quarter` or `time_of_year` is given or
the index has a column `Quarter`, `time`.

## Details

For a `surveyIdx` object, `sd_log` is derived from the bootstrap
interval, `(log(up) - log(lo)) / (2 * z)` with `z` the normal quantile
of its confidence level. For a stratified index it is derived from the
coefficient of variation, `sqrt(log(1 + cv^2))`.

In SPiCT, the index, time and `sd_log` of a survey go into `inp$obsI`,
`inp$timeI` and, relative to each other, `inp$stdevfacI`.

## See also

[`as_surveyindex()`](https://tokami.github.io/DATRASextra/reference/as_surveyindex.md),
[`calc_stratified_index()`](https://tokami.github.io/DATRASextra/reference/calc_stratified_index.md)

## Examples

``` r
x <- add_swept_area(add_total_numbers_by_haul(dab))
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
#> Swept-area missingness and imputation by survey and gear:
#>   survey gear n_records n_imputed prop_imputed n_NA prop_NA
#>  NS-IBTS  GOV      2660       812        0.305    0       0
si <- calc_stratified_index(x)
#> Warning: 8 stratum/strata with only one haul excluded from variance calculation (variance undefined).
as_index_table(si, quarter = 1)
#>   year group      index         lo         up     sd_log     time
#> 1 2020 HaulN 5739999780 4948878485 6531121076 0.06976292 2020.125
#> 2 2021 HaulN 5163079870 4158739995 6167419746 0.09833921 2021.125
#> 3 2022 HaulN 6061638260 5269275776 6854000745 0.06617293 2022.125
#> 4 2023 HaulN 5508070531 4847525842 6168615220 0.06071668 2023.125

## One series per quarter, with the time from the column Quarter
si <- calc_stratified_index(x, by = c("Year", "Quarter"))
#> Warning: 56 stratum/strata with only one haul excluded from variance calculation (variance undefined).
as_index_table(si)
#>   year group Quarter      index         lo         up     sd_log     time
#> 1 2020 HaulN       1 4326777631 3381878001 5271677261 0.11005126 2020.125
#> 2 2020 HaulN       3 7327654919 6125747501 8529562336 0.08287817 2020.625
#> 3 2021 HaulN       1 2995694095 2518016830 3473371359 0.08062797 2021.125
#> 4 2021 HaulN       3 8039096254 6463100873 9615091636 0.09898364 2021.625
#> 5 2022 HaulN       1 4616367162 4134941205 5097793119 0.05226605 2022.125
#> 6 2022 HaulN       3 7213901078 5998565268 8429236887 0.08511309 2022.625
#> 7 2023 HaulN       1 4644998225 3935213970 5354782479 0.07708206 2023.125
#> 8 2023 HaulN       3 6467867776 5523297473 7412438079 0.07380599 2023.625
```
