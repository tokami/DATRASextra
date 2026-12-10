# Remove hauls of levels with few positive hauls

Removes the hauls of the levels of categorical variables (e.g. gears or
ships) that have fewer than `min_positive` positive hauls. The effects
of such levels in a model of catch rates are not estimable, or rest on
one or two hauls.

## Usage

``` r
drop_sparse_levels(
  x,
  positive,
  vars = c("Gear", "Ship"),
  min_positive = 3,
  verbose = TRUE
)
```

## Arguments

- x:

  A `datras_raw` object or a data frame of hauls (e.g. its `HH`).

- positive:

  Which hauls caught the species: a logical vector with one element per
  haul, or the name of a column of the hauls. A numeric column counts as
  positive where it is above zero, and a matrix column (e.g. `HaulN` by
  length class) where any of its columns is.

- vars:

  Names of the categorical variables to check. Default
  `c("Gear", "Ship")`.

- min_positive:

  Minimum number of positive hauls a level must have. Default 3.

- verbose:

  Logical; if `TRUE` (default), prints the removed levels.

## Value

`x` without the hauls of the removed levels (and their `HL` and `CA`
records), with the attribute `"dropped"`: a data frame with one row per
removed level and the columns `variable`, `level`, `hauls` and
`positive`, the numbers of hauls and positive hauls of the level when it
was removed.

## Details

The variables are checked in turn, and the checks repeated until no
level is removed, because removing the hauls of one variable's level
(e.g. a ship) lowers the counts of the levels of the others (e.g. the
gear the ship used). Hauls with a missing value in a variable are kept.
Factor columns among `vars` lose their unused levels.

## See also

[`prune_datras()`](https://tokami.github.io/DATRASextra/reference/prune_datras.md),
[`add_total_numbers_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_numbers_by_haul.md)

## Examples

``` r
x <- add_total_numbers_by_haul(dab)
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
## ships with fewer than 150 hauls that caught dab
x <- drop_sparse_levels(x, "HaulN", vars = c("Gear", "Ship"),
                        min_positive = 150)
#> Removed 384 of 2660 hauls (217 positive) of levels with fewer than 150 positive hauls:
#>  variable level hauls positive
#>      Ship  58G2   175      116
#>      Ship  58UO   209      101
attr(x, "dropped")
#>   variable level hauls positive
#> 1     Ship  58G2   175      116
#> 2     Ship  58UO   209      101
```
