# Map columns of a prediction grid

Draws one map per column of a regular prediction grid, e.g. depth,
survey coverage or where a model predicts, with land, the boundaries of
ICES areas and hauls. Numeric columns are shown in classes of a
continuous palette, logical, character and factor columns as categories.

## Usage

``` r
plot_grid(
  grid,
  vars,
  hauls = NULL,
  coords = c("X", "Y"),
  crs = 3035,
  units = c("km", "m"),
  areas = NULL,
  area_labels = TRUE,
  plot_map = TRUE,
  map_scale = 50,
  col = NULL,
  n_breaks = 7,
  breaks = NULL,
  transform = c("none", "sqrt", "log1p", "log10"),
  main = NULL,
  xlim = NULL,
  ylim = NULL,
  nrow = NULL,
  legend = TRUE,
  legend_pos = "topright",
  logical_labels = c("TRUE", "FALSE"),
  xlab = NULL,
  ylab = NULL,
  hauls_col = "#D55E00",
  hauls_cex = 0.3,
  resolution = NULL,
  add = FALSE
)
```

## Arguments

- grid:

  A data frame with one row per grid node and the columns named by
  `coords` on a regular grid, e.g. from
  [`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md).

- vars:

  Names of the columns to map, one panel each.

- hauls:

  Optional hauls to add as points: a data frame or `datras_raw` object
  with the columns named by `coords` (e.g. from
  [`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md)),
  or a list of them with one element per panel.

- coords:

  Names of the coordinate columns. Default `c("X", "Y")`.

- crs:

  Coordinate reference system of `coords`, as an EPSG code. Default
  3035, as from
  [`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md);
  4326 for longitude and latitude.

- units:

  Units of projected coordinates, `"km"` (default, as from
  [`add_xy()`](https://tokami.github.io/DATRASextra/reference/add_xy.md))
  or `"m"`.

- areas:

  Optional name of a column of area codes, e.g. `"Area_27"` from
  [`add_ices_areas()`](https://tokami.github.io/DATRASextra/reference/add_ices_areas.md).
  Boundaries are drawn along the cell edges where the area changes.

- area_labels:

  Logical. Label the areas of `areas`. Default `TRUE`.

- plot_map:

  Logical. Draw land, from
  [`get_land()`](https://tokami.github.io/DATRASextra/reference/get_land.md)
  (needs sf). Default `TRUE`.

- map_scale:

  Scale of the land polygons, 50 (default) or 110.

- col:

  Optional colours. For numeric columns, colours that are interpolated
  to the number of classes; for categorical columns, one colour per
  category, best named by category. Logical columns default to teal for
  `TRUE` and sand for `FALSE`. A list gives the colours of each panel,
  by position or named by column; `NULL` elements take the defaults.

- n_breaks:

  Approximate number of classes of numeric columns. Default 7.

- breaks:

  Optional class limits of numeric columns, in the units of the column.

- transform:

  Transform of numeric columns before the classes are made: `"none"`
  (default), `"sqrt"`, `"log1p"` or `"log10"`. The legend shows the
  untransformed values.

- main:

  Optional panel titles, one per column of `vars`. Default: the column
  names.

- xlim, ylim:

  Optional map limits, in the units of `coords`. Default: the extent of
  the grid.

- nrow:

  Number of rows of panels. Default: one row for up to three panels.

- legend:

  Logical. Draw a legend in each panel. Default `TRUE`.

- legend_pos:

  Position of the legend, as in
  [`graphics::legend()`](https://rdrr.io/r/graphics/legend.html).
  Default `"topright"`.

- logical_labels:

  Legend labels of `TRUE` and `FALSE` in logical columns, e.g.
  `c("predicted", "not predicted")`.

- xlab, ylab:

  Axis titles. Default: `"X (km)"` and `"Y (km)"` for projected
  coordinates, `"Longitude"` and `"Latitude"` for `crs = 4326`.

- hauls_col, hauls_cex:

  Colour and size of the haul points.

- resolution:

  Grid spacing. If `NULL` (default), taken from the spacing of `grid`.

- add:

  Logical. If `FALSE` (default), the panels are arranged with
  `par(mfrow)`, which is restored afterwards; the panels share the axis
  titles, and the tick labels are drawn only along the left and bottom
  panels. If `TRUE`, the panels are drawn into the current layout, e.g.
  one set up with
  [`graphics::layout()`](https://rdrr.io/r/graphics/layout.html), each
  with its own axes.

## Value

Invisibly, a list with one element per panel, with the class limits
(`breaks`, numeric columns only), `labels` and `col` of the legend.

## Details

The grid must have one row per node; subset a year first when it has a
`year` column. Missing values are left blank. Land is transformed to
`crs` and drawn over the cells, so that cells along the coast do not
hide it.

## See also

[`make_survey_grid()`](https://tokami.github.io/DATRASextra/reference/make_survey_grid.md),
[`add_grid_support()`](https://tokami.github.io/DATRASextra/reference/add_grid_support.md),
[`add_grid_occupancy()`](https://tokami.github.io/DATRASextra/reference/add_grid_occupancy.md),
[`plot_datras_overview()`](https://tokami.github.io/DATRASextra/reference/plot_datras_overview.md)

## Examples

``` r
if (requireNamespace("RANN", quietly = TRUE)) {
  hh <- dab[["HH"]]
  grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.1, max_dist = 0.2)
  grid <- add_grid_support(grid, hh$lon, hh$lat, hh$Year, max_dist = 0.2)
  names(grid)[1:2] <- c("lon", "lat")
  grid <- add_ices_areas(grid, vars = "Area_27", verbose = FALSE)

  ## a grid in longitude and latitude, with the ICES areas
  plot_grid(grid, c("coverage", "supported"), coords = c("lon", "lat"),
            crs = 4326, areas = "Area_27", hauls = hh)
}

```
