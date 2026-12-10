# Flag grid nodes near the hauls with catch

Adds columns to a prediction grid that show where a species occurs:
`occupied_years`, the number of years with a positive haul within
`max_dist` of a node, and `occupied`, whether this is at least
`min_years` and the node lies within the depth range of the positive
hauls. Predictions far from any positive haul are near zero but very
uncertain, and with few positive hauls an isolated haul can create a
patch of high density with a wide interval; restricting the prediction
grid to the occupied nodes avoids both.

## Usage

``` r
add_grid_occupancy(
  grid,
  x,
  y,
  time = NULL,
  max_dist,
  min_years = 1,
  depth = NULL,
  depth_probs = c(0, 1),
  depth_col = "Depth",
  coords = c("X", "Y"),
  fill_gaps = NULL,
  resolution = NULL
)
```

## Arguments

- grid:

  A data frame with the columns named by `coords`, and optionally `year`
  and a depth column, e.g. from
  [`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md)
  and
  [`add_bathymetry()`](https://tokami.github.io/DATRASextra/reference/add_bathymetry.md).

- x, y:

  Numeric vectors of the coordinates of the positive hauls, in the units
  of `coords`.

- time:

  Vector of haul years, the same length as `x`. If `NULL`, all hauls
  count as one year.

- max_dist:

  Distance, in the units of `coords`, within which a positive haul
  occupies a node.

- min_years:

  Minimum number of years with a positive haul within `max_dist` for a
  node to be `occupied`. Default 1.

- depth:

  Optional numeric vector of the depths of the positive hauls, the same
  length as `x`. When given, `occupied` also requires the depth of the
  node (column `depth_col`) to lie within the range of `depth`. If all
  of `depth` are `NA`, the range is unknown and `in_depth_range` and
  `occupied` are `FALSE` for all nodes, with a warning.

- depth_probs:

  Probabilities of
  [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html) for the
  depth range. Default `c(0, 1)`: from the shallowest to the deepest
  positive haul.

- depth_col:

  Name of the depth column of `grid`. Default `"Depth"`.

- coords:

  Names of the coordinate columns of `grid`. Default `c("X", "Y")`, as
  from
  [`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md).

- fill_gaps, resolution:

  As in
  [`add_grid_support()`](https://tokami.github.io/DATRASextra/reference/add_grid_support.md).

## Value

`grid` with the columns `occupied_years` (integer), `in_depth_range`
(logical; only when `depth` is given) and `occupied` (logical) added.

## Details

Distances are measured in the units of `coords`. With
`coords = c("lon", "lat")` they are in degrees, in which a degree of
longitude is shorter than a degree of latitude; project the coordinates
first (e.g. with
[`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md))
when distances should be equal in all directions. Hauls with missing
coordinates are ignored.

When `grid` has a `year` column, `occupied_years` and `occupied` are the
same for all years of a node.

## See also

[`add_grid_support()`](https://tokami.github.io/DATRASextra/reference/add_grid_support.md)
for the coverage by all hauls,
[`get_grid_distance()`](https://tokami.github.io/DATRASextra/reference/get_grid_distance.md),
[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md)

## Examples

``` r
if (requireNamespace("RANN", quietly = TRUE)) {
  x <- add_total_numbers_by_haul(dab)
  hh <- x[["HH"]]
  grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2, max_dist = 0.3)

  ## nodes within 0.5 degrees of positive hauls from at least 2 years
  pos <- hh[rowSums(as.matrix(hh$HaulN)) > 0, ]
  grid <- add_grid_occupancy(grid, pos$lon, pos$lat, pos$Year,
                             max_dist = 0.5, min_years = 2)
  table(grid$occupied_years)
  grid <- grid[grid$occupied, ]
}
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm
```
