# Flag grid nodes covered by the hauls of each year

Adds two columns to a prediction grid from
[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md)
that show where the survey actually sampled: `supported`, whether the
hauls of a year (and its neighbouring years) cover a node, and
`coverage`, the share of years in which a node is covered. Predictions
in nodes without support are extrapolations.

## Usage

``` r
add_grid_support(
  grid,
  x,
  y,
  time,
  max_dist,
  fill_gaps = NULL,
  window = 1,
  resolution = NULL,
  by = NULL,
  depth = NULL,
  depth_probs = c(0, 1),
  depth_col = "Depth",
  min_coverage = NULL,
  depth_tol = NULL,
  min_hauls = 1
)
```

## Arguments

- grid:

  A data frame with columns `X` and `Y` on a regular grid, and
  optionally `year` and a depth column, e.g. from
  [`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md)
  and
  [`add_bathymetry()`](https://tokami.github.io/DATRASextra/reference/add_bathymetry.md).

- x, y:

  Numeric vectors of haul coordinates, in the units of the grid.

- time:

  Vector of haul years, the same length as `x`.

- max_dist, fill_gaps:

  Distances as in
  [`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md).

- window:

  Non-negative number. A node is `supported` in a year when hauls from
  years at most `window` away cover it. Default 1: the year itself and
  the years before and after.

- resolution:

  Grid spacing. If `NULL` (default), taken from the spacing of `grid`.

- by:

  Optional vector the same length as `x`, e.g. the quarter of each haul.
  The columns are then computed separately for the hauls of each value,
  and named with the value as suffix (e.g. `coverage_1`, `coverage_3`).
  Hauls with `NA` in `by` are not used.

- depth:

  Optional numeric vector of haul depths, the same length as `x`. When
  given, the column `in_depth_range` is added, whether the depth of the
  node (column `depth_col`) lies within the depth range of the hauls,
  and `supported` also requires it. If none of the hauls (of a group of
  `by`) has a depth, the range is unknown and `in_depth_range` is
  `FALSE` for all nodes, with a warning.

- depth_probs:

  Probabilities of
  [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html) for the
  depth range. Default `c(0, 1)`: from the shallowest to the deepest
  haul.

- depth_col:

  Name of the depth column of `grid`. Default `"Depth"`.

- min_coverage:

  Optional number between 0 and 1. When given, `supported` also requires
  `coverage >= min_coverage`, e.g. to keep the nodes the survey covers
  regularly.

- depth_tol:

  Optional positive number for the local depth support. When given
  (requires `depth`), the columns `local_depth_hauls`, the number of
  hauls within `max_dist` of a node whose depth lies within a factor of
  `1 + depth_tol` of the depth of the node, and `local_depth_ok`,
  whether this is at least `min_hauls`, are added, and `supported` also
  requires `local_depth_ok`. E.g. `depth_tol = 0.35`: hauls at 74-135 m
  support a node at 100 m.

- min_hauls:

  Minimum number of hauls at a similar depth for `local_depth_ok`.
  Default 1. Only used with `depth_tol`.

## Value

`grid` with the columns `in_depth_range` (logical; only when `depth` is
given), `local_depth_hauls` (integer) and `local_depth_ok` (logical;
both only when `depth_tol` is given), `supported` (logical; only when
`grid` has a `year` column, otherwise coverage by all hauls) and
`coverage` (numeric between 0 and 1) added, with a suffix for each value
of `by` when given.

## Details

A node is covered by a set of hauls when it lies within `max_dist` of
one of them, after filling gaps with `fill_gaps`, exactly as in
[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md).

`coverage` is computed per node from the hauls of each year alone,
without `window`. The years counted are those in `grid$year` when the
grid has a `year` column, so that years without hauls count as not
covered, and those in `time` otherwise (with `by`, those of the hauls of
each value).

Surveys sampled in several quarters usually cover different areas in
each. Use `by` with the quarter of the hauls, or run the function per
quarter (see the examples). With `by`, only the columns by value are
added; call the function once more without `by` for the columns of all
hauls together.

The depth range (`depth`) is that of all hauls, so a node can lie within
it although the hauls near it are all much deeper or shallower, e.g. a
narrow coastal slope next to a deep trench that is fished only in the
trench. A model with a depth effect then predicts for this slope from
hauls elsewhere at that depth, without hauls nearby that confirm it.
`depth_tol` flags such nodes: a node is only supported when at least
`min_hauls` hauls within `max_dist` were taken at a similar depth. The
depths are compared on the log scale, so the tolerance is relative, and
the hauls of all years (of a group of `by`) count, without `window` and
`fill_gaps`. Hauls or nodes without depth do not count.

## See also

[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md),
[`add_grid_occupancy()`](https://tokami.github.io/DATRASextra/reference/add_grid_occupancy.md)

## Examples

``` r
if (requireNamespace("RANN", quietly = TRUE)) {
  hh <- dab[["HH"]]
  hh <- hh[!is.na(hh$lon) & !is.na(hh$lat), ]
  years <- as.numeric(as.character(hh$Year))
  grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2,
                           max_dist = 0.3, time = sort(unique(years)))

  ## One quarter
  q1 <- hh$Quarter == "1"
  g1 <- add_grid_support(grid, hh$lon[q1], hh$lat[q1], years[q1],
                         max_dist = 0.3)
  table(g1$supported, g1$year)

  ## Nodes covered in at least a quarter of the years
  core <- g1[g1$coverage >= 0.25, ]

  ## Each quarter, without years: nodes covered in at least a quarter of
  ## the years and within the 1-99 % depth range of the hauls
  nodes <- unique(grid[, c("X", "Y")])
  nodes$Depth <- 20 + 30 * (nodes$X - min(nodes$X)) / diff(range(nodes$X))
  gq <- add_grid_support(nodes, hh$lon, hh$lat, years, max_dist = 0.3,
                         by = hh$Quarter, depth = hh$Depth,
                         depth_probs = c(0.01, 0.99), min_coverage = 0.25)
  head(gq)

  ## Also require at least 3 hauls within 0.3 degrees at a depth within
  ## 35 % of the depth of the node
  gl <- add_grid_support(nodes, hh$lon, hh$lat, years, max_dist = 0.3,
                         by = hh$Quarter, depth = hh$Depth,
                         depth_tol = 0.35, min_hauls = 3)
  table(gl$local_depth_ok_1)
}
#> 
#> FALSE  TRUE 
#>  1663   422 
```
