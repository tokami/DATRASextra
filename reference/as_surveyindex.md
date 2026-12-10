# Prepare a `datras_raw` object for the surveyIndex package

Sets the variables that `surveyIndex::getSurveyIdx()` expects: the
matrix `Nage` with the response of each haul, `ctime` (the year as a
number) and factors of the categorical variables without unused levels.

## Usage

``` r
as_surveyindex(
  x,
  var = "HaulN",
  length_class = NULL,
  by_length_class = FALSE,
  scale = 1,
  factors = c("Year", "Gear", "Ship", "Quarter"),
  drop = c("N", "Wgt")
)
```

## Arguments

- x:

  A `datras_raw` object, with the catch column `var` (see
  [`add_total_numbers_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_numbers_by_haul.md)
  and
  [`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md)).

- var:

  Name of the catch column: `"HaulN"` (default) or `"HaulWgt"`.

- length_class:

  Length classes to use, as in
  [`get_haul_catch()`](https://tokami.github.io/DATRASextra/reference/get_haul_catch.md).
  `NULL` (default): all.

- by_length_class:

  Logical. If `FALSE` (default), `Nage` has one column, the catch summed
  over `length_class`. If `TRUE`, one column per length class, so that
  `surveyIndex::getSurveyIdx()` gives an index for each (as for age
  groups).

- scale:

  Number the catch is multiplied by, e.g. `1 / 1000` for the weight in t
  from `HaulWgt` in kg (the default unit of
  [`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md)).
  Default 1.

- factors:

  Columns of `HH` to turn into factors without unused levels. Default
  `c("Year", "Gear", "Ship", "Quarter")`; columns that are missing are
  skipped.

- drop:

  Columns of `HH` to remove, by default the numbers and weight at length
  (`N`, `Wgt`) that are not needed by the model and take memory.

## Value

`x` with the columns `Nage` (a matrix) and `ctime` added to `HH`.

## Details

`surveyIndex::getSurveyIdx()` treats the columns of `Nage` as age
groups, named by numbers. With `by_length_class = TRUE` the columns are
named `1`, `2`, ... and the attribute `"length_classes"` of `Nage` gives
the length class of each.

## See also

[`as_index_table()`](https://tokami.github.io/DATRASextra/reference/as_index_table.md),
[`get_haul_catch()`](https://tokami.github.io/DATRASextra/reference/get_haul_catch.md)

## Examples

``` r
x <- add_total_numbers_by_haul(dab, length_cuts = c(0, 20, Inf))
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
xs <- as_surveyindex(x, length_class = "(20-Inf]")
head(xs[["HH"]]$Nage)
#>        1
#> [1,] 118
#> [2,]  58
#> [3,]  92
#> [4,]  67
#> [5,]  55
#> [6,]   0

## one "age group" per length class
xs <- as_surveyindex(x, by_length_class = TRUE)
attr(xs[["HH"]]$Nage, "length_classes")
#>          1          2 
#>   "(0-20]" "(20-Inf]" 

if (FALSE) { # \dontrun{
fit <- surveyIndex::getSurveyIdx(xs, ages = 1:2, predD = grid, ...)
} # }
```
