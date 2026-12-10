# Distance from hauls to the nearest grid node

Returns, for each haul, the distance to the nearest node of a prediction
grid, e.g. to fit a model only to the hauls near the area of prediction.
Hauls far from it add zeros that pull the spatial field down without
informing the prediction.

## Usage

``` r
get_grid_distance(x, y, grid, coords = c("X", "Y"))
```

## Arguments

- x, y:

  Numeric vectors of haul coordinates, in the units of `coords`.

- grid:

  A data frame with the columns named by `coords`.

- coords:

  Names of the coordinate columns of `grid`. Default `c("X", "Y")`, as
  from
  [`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md).

## Value

A numeric vector of distances, in the units of the coordinates, the same
length as `x`; `NA` for hauls with missing coordinates.

## See also

[`add_grid_occupancy()`](https://tokami.github.io/DATRASextra/reference/add_grid_occupancy.md),
[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md)

## Examples

``` r
if (requireNamespace("RANN", quietly = TRUE)) {
  hh <- dab[["HH"]]
  grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2, max_dist = 0.3)
  grid <- grid[grid$Y > 55, ]

  ## hauls within 0.5 degrees of the grid
  d <- get_grid_distance(hh$lon, hh$lat, grid)
  x <- subset(dab, haul.id %in% hh$haul.id[d <= 0.5])
}
```
