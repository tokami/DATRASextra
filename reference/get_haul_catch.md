# Catch per haul of selected length classes

Returns the numbers or weight per haul from the columns added by
[`add_total_numbers_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_numbers_by_haul.md)
and
[`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md),
summed over all or selected length classes, e.g. the response of a model
of catch rates.

## Usage

``` r
get_haul_catch(x, var = "HaulN", length_class = NULL)
```

## Arguments

- x:

  A `datras_raw` object or a data frame of hauls (e.g. its `HH`).

- var:

  Name of the column: `"HaulN"` (default) or `"HaulWgt"`, or any numeric
  column or matrix column of the hauls.

- length_class:

  Length classes to sum: names of the columns of `var` (e.g.
  `"(35-Inf]"`) or their positions. `NULL` (default) sums all.

## Value

A numeric vector with one element per haul.

## See also

[`summarise_catch()`](https://tokami.github.io/DATRASextra/reference/summarise_catch.md),
[`add_total_numbers_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_numbers_by_haul.md),
[`as_surveyindex()`](https://tokami.github.io/DATRASextra/reference/as_surveyindex.md)

## Examples

``` r
x <- add_total_numbers_by_haul(dab, length_cuts = c(0, 20, Inf))
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
colnames(x[["HH"]]$HaulN)
#> [1] "(0-20]"   "(20-Inf]"
total <- get_haul_catch(x)
large <- get_haul_catch(x, length_class = "(20-Inf]")
mean(large > 0)
#> [1] 0.7808271
```
