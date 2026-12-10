# ICES statistical rectangles

`get_statrec()` returns the ICES statistical rectangle (e.g. `"37F3"`)
of positions, and `get_statrec_coords()` the coordinates of rectangles.

## Usage

``` r
get_statrec(lon, lat)

get_statrec_coords(statrec, where = c("midpoint", "corner"))
```

## Arguments

- lon, lat:

  Numeric vectors of longitude and latitude in decimal degrees, of the
  same length.

- statrec:

  Character vector of rectangle codes.

- where:

  `"midpoint"` (default) or `"corner"` (south-west corner).

## Value

`get_statrec()`: a character vector of rectangle codes, `NA` for missing
positions and positions outside the rectangles. `get_statrec_coords()`:
a data frame with the columns `lon` and `lat`, `NA` for invalid codes.

## Details

Rectangles are 30' of latitude by 1 degree of longitude. Rows are
numbered `01` to `99` from 36 degrees N to 85 degrees 30' N. Columns are
a letter for each 10 degrees of longitude and a digit for each degree,
from `A0` at 44 degrees W to `M8` at 68 degrees E. `A` only has `A0` to
`A3` (44 to 40 degrees W), and the letter `I` is not used. A position on
the boundary between rectangles belongs to the rectangle to its north
and east. See
<https://www.ices.dk/data/maps/Pages/ICES-statistical-rectangles.aspx>.

## See also

[`add_ices_areas()`](https://tokami.github.io/DATRASextra/reference/add_ices_areas.md)

## Examples

``` r
get_statrec(lon = c(3.2, -0.5, 10.55), lat = c(54.1, 58.2, 58.2))
#> [1] "37F3" "45E9" "45G0"
get_statrec_coords(c("37F3", "45E9"))
#>    lon   lat
#> 1  3.5 54.25
#> 2 -0.5 58.25
```
