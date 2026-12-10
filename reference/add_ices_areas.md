# Add ICES areas to hauls or grid cells

Adds ICES area columns (e.g. `Area_27` such as `"4.a"` or `"3.a.20"`) to
the `HH` table of a `datras_raw` object or to a data frame such as a
prediction grid. Areas are assigned from the position (`lon`, `lat`) or
from the ICES statistical rectangle (`StatRec`), using internal tables
derived from the ICES area and rectangle shapefiles, so no spatial
packages are needed.

## Usage

``` r
add_ices_areas(
  x,
  vars = c("Area_Full", "Area_27", "Ecoregion"),
  by = c("position", "statrec"),
  lon = "lon",
  lat = "lat",
  verbose = TRUE
)
```

## Arguments

- x:

  A `datras_raw` object or a data frame with the columns named by `lon`
  and `lat`, or a `StatRec` column.

- vars:

  Character vector naming the columns to add. Any of `"Area_Full"`,
  `"Area_27"`, `"SubArea"`, `"Division"`, `"SubDivisio"`, `"Ecoregion"`
  and `"StatRec"`. Defaults to `c("Area_Full", "Area_27", "Ecoregion")`.

- by:

  `"position"` (default) assigns the area of the position, and
  `"statrec"` the area that covers most of the sea surface of the
  rectangle. See Details.

- lon, lat:

  Names of the longitude and latitude columns (decimal degrees). Default
  `"lon"` and `"lat"`.

- verbose:

  Logical; if `TRUE` (default), prints a message summarising how many
  rows were matched.

## Value

`x` with the requested columns added (or overwritten), in `HH` for a
`datras_raw` object.

## Details

Most ICES statistical rectangles lie in one area. With
`by = "position"`, positions in the rectangles that cross an area
boundary (e.g. between the Skagerrak, the Kattegat and the North Sea)
are assigned by point in polygon, using the area boundaries within these
rectangles simplified to 100 m. A position on land in such a rectangle
gets the nearest area. A position exactly on an area boundary that is
also a rectangle boundary (e.g. 57 30'N between 4.a and 4.b) gets the
area of the rectangle to its north or east. Rows without a position fall
back to the `StatRec` column, if there is one.

With `by = "statrec"`, every row gets the area that covers most of the
sea surface of its rectangle, taken from the `StatRec` column or, if
there is none, from the position (see
[`get_statrec()`](https://tokami.github.io/DATRASextra/reference/get_statrec.md)).
This matches the areas used for data reported by rectangle, but assigns
the hauls near an area boundary to the area of the rectangle.

`Ecoregion` is always assigned by rectangle, as in the ICES rectangle
shapefile. `"StatRec"` in `vars` adds the rectangle of the position, for
example for data without rectangles; an existing `StatRec` column is
then overwritten. Rectangles without sea surface and positions outside
the rectangles get `NA`.

The tables were derived from `ICES_Areas_20160601_cut_dense_3857` and
`ICES_Statistical_Rectangles_Eco` (<https://gis.ices.dk>); see
[`reference_tables()`](https://tokami.github.io/DATRASextra/reference/reference_tables.md).

If a requested column already exists, it is overwritten.

## See also

[`get_statrec()`](https://tokami.github.io/DATRASextra/reference/get_statrec.md),
[`add_species_info()`](https://tokami.github.io/DATRASextra/reference/add_species_info.md)

## Examples

``` r
## Add default columns (Area_Full, Area_27, Ecoregion)
dab2 <- add_ices_areas(dab)
#> Matched 2660 of 2660 hauls to ICES areas (387 in rectangles split between areas).
head(dab2$HH[, c("StatRec", "Area_Full", "Area_27", "Ecoregion")])
#>   StatRec Area_Full Area_27         Ecoregion
#> 1    42F7    27.4.b     4.b Greater North Sea
#> 2    42F6    27.4.b     4.b Greater North Sea
#> 3    41F7    27.4.b     4.b Greater North Sea
#> 4    41F6    27.4.b     4.b Greater North Sea
#> 5    42F2    27.4.b     4.b Greater North Sea
#> 6    42F1    27.4.b     4.b Greater North Sea

## Add only Area_27, from the reported rectangles
dab3 <- add_ices_areas(dab, vars = "Area_27", by = "statrec")
#> Matched 2660 of 2660 hauls to ICES areas.

## A data frame of positions (e.g. a prediction grid): Skagerrak, Kattegat
## and northern North Sea in the same rectangle (44G0, 44F7)
pos <- data.frame(lon = c(10.2, 10.8, 7.2, 7.8), lat = c(57.8, 57.6, 57.7, 57.9))
add_ices_areas(pos, vars = c("StatRec", "Area_27"))
#> Matched 4 of 4 rows to ICES areas (4 in rectangles split between areas).
#>    lon  lat StatRec Area_27
#> 1 10.2 57.8    44G0  3.a.20
#> 2 10.8 57.6    44G0  3.a.21
#> 3  7.2 57.7    44F7     4.a
#> 4  7.8 57.9    44F7  3.a.20
```
