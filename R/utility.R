
##' DATRASextra package
##'
##' @keywords internal
##' @importFrom graphics abline axis barplot box hist image layout legend lines mtext par plot.new points polygon
##' @importFrom grDevices grey
##' @importFrom stats approx coefficients lm median na.omit predict quantile qt reshape setNames var weighted.mean xtabs
##' @importFrom utils capture.output data getFromNamespace setTxtProgressBar txtProgressBar write.table
"_PACKAGE"

utils::globalVariables(c(
  "DataType", "Depth", "Gear", "HaulVal", "IndWgt", "Quarter",
  "SpecVal", "StdSpecRecCode", "Survey", "Valid_Aphia", "Year",
  "haul.id", "species_info"
))



## Main functions ----------------------------------------------------------------


##' @title List all surveys in the DATRAS data base
##'
##' @return A vector with survey names.
##'
##' @export
list_surveys <- function() {
  .ref_data("survey_info")
}


## A bundled reference table (species_info, survey_info, ...). Code in the
## namespace does not see the package's lazy data unless the package is
## attached, so DATRASextra::f() would fail with "object not found". The table
## is first looked up as before from the calling function (namespace, global
## environment, search path), so that a modified copy of the user is used, and
## otherwise taken from the package.
.ref_data <- function(name) {
  x <- get0(name, envir = parent.frame())
  if (is.null(x)) x <- getExportedValue("DATRASextra", name)
  x
}


##' Load dissolved Natural Earth land polygon
##'
##' If download_map = FALSE, loads a dissolved land polygon shipped with the
##' package (Natural Earth 1:50m), used for offline plotting.
##'
##' @param download_map Logical. If `FALSE` the download map included in
##'   DATRASextra is used for plotting (with 1:50m scale). If `TRUE`, a map is
##'   downloaded with [rnaturalearth::ne_download()] and the specified scale.
##' @param scale Scale of the map to be downloaded by
##'   [rnaturalearth::ne_download()]. (Only used if download_map = TRUE).
##'
##' @return An sf object (single MULTIPOLYGON) in EPSG:4326.
##' @source Natural Earth via rnaturalearth.
get_land <- function(download_map = FALSE, scale = 50) {

  if (!download_map) {
    fname <- if (scale == 110) "land_nea_110m.rds" else "land_nea_50m.rds"
    path <- system.file("extdata", fname, package = "DATRASextra")
    if (nzchar(path)) return(readRDS(path))
  }

  if (!requireNamespace("rnaturalearth", quietly = TRUE)) {
    stop("To download land polygons, install 'rnaturalearth'.")
  }

  rnaturalearth::ne_download(
    scale = scale, type = "land", category = "physical", returnclass = "sf"
  )
}


##' Add species information to CA and HL tables
##'
##' @description
##' Adds one or more columns from `species_info` to the `CA` and/or `HL`
##' elements of a DATRAS-like object by matching `Valid_Aphia` in the table
##' to `WoRMS_AphiaID` in `species_info`.
##'
##' The function preserves the original row order of each table and performs
##' a left join, meaning that rows with no matching species information are
##' retained and receive `NA` in the added columns.
##'
##' For this type of lookup, the function uses [base::match()], which is
##' typically faster and simpler than [base::merge()] when only selected
##' columns need to be appended and the original row order should be kept.
##'
##' @param x A DATRAS-like object containing at least optional `CA` and/or `HL`
##'   data frames.
##' @param vars Character vector giving the names of columns in `species_info`
##'   to add. If `NULL`, all columns except `WoRMS_AphiaID` are added.
##' @param verbose Logical; if `TRUE`, progress messages are printed.
##'
##' @details
##' The lookup is based on the correspondence between:
##' \itemize{
##'   \item `x[["CA"]][["Valid_Aphia"]]` or `x[["HL"]][["Valid_Aphia"]]`
##'   \item `species_info[["WoRMS_AphiaID"]]`
##' }
##'
##' If any requested columns already exist in `CA` or `HL`, they are
##' overwritten.
##'
##' @return
##' The input object `x`, with the requested columns added to the `CA` and/or
##' `HL` elements where present.
##'
##' @examples
##' ## Add all available species information
##' ## x <- add_species_info(x)
##'
##' ## Add only selected columns
##' ## x <- add_species_info(x, vars = c("ScientificName", "FishBase"))
##'
##' @export
add_species_info <- function(x, vars = NULL, verbose = TRUE) {

  .check_class_datras(x)

  species_info <- .ref_data("species_info")

  if (!is.data.frame(species_info)) {
    stop("'species_info' must be a data.frame.")
  }

  if (!"WoRMS_AphiaID" %in% names(species_info)) {
    stop("'species_info' must contain a column named 'WoRMS_AphiaID'.")
  }

  if (is.null(vars)) {
    vars <- setdiff(names(species_info), "WoRMS_AphiaID")
    if (verbose) {
      message(
        "No variables selected. Adding all columns of species_info except ",
        "'WoRMS_AphiaID'."
      )
    }
  }

  if (!is.character(vars)) {
    stop("'vars' must be a character vector or NULL.")
  }

  missing_vars <- setdiff(vars, names(species_info))
  if (length(missing_vars) > 0) {
    stop(
      "The following 'vars' are not found in 'species_info': ",
      paste(missing_vars, collapse = ", ")
    )
  }

  ## Internal helper to add species information to one table
  add_to_table <- function(tab, tab_name) {

    if (!is.data.frame(tab) || nrow(tab) == 0) {
      return(tab)
    }

    if (!"Valid_Aphia" %in% names(tab)) {
      warning("Skipping ", tab_name, ": column 'Valid_Aphia' not found.")
      return(tab)
    }

    ind <- match(tab[["Valid_Aphia"]], species_info[["WoRMS_AphiaID"]])

    ## Assign matched columns directly to preserve row order and avoid
    ## rebuilding the full data frame unnecessarily
    tab[vars] <- species_info[ind, vars, drop = FALSE]

    if (verbose) {
      message("Added ", paste(vars, collapse = ", "), " to ", tab_name, ".")
    }

    tab
  }

  if ("CA" %in% names(x)) {
    x[["CA"]] <- add_to_table(x[["CA"]], "CA")
  }

  if ("HL" %in% names(x)) {
    x[["HL"]] <- add_to_table(x[["HL"]], "HL")
  }

  x
}



##' Get WoRMS AphiaIDs from species names
##'
##' @description
##' Retrieves WoRMS AphiaIDs for one or more scientific species names.
##' By default, the function matches names against the internal
##' `species_info` table. Optionally, it can query the \pkg{worrms}
##' package to look up AphiaIDs directly from WoRMS.
##'
##' @param species A character vector of scientific species names.
##' @param use_worrms Logical; if `TRUE`, AphiaIDs are retrieved using
##'   [worrms::wm_name2id()]. If `FALSE` (default), names are matched against
##'   the internal `species_info` table.
##'
##' @return
##' If `use_worrms = FALSE`, an integer vector of WoRMS AphiaIDs with the same
##' length and order as `x`. Names not found in `species_info` return `NA`.
##'
##' If `use_worrms = TRUE`, the value returned by [worrms::wm_name2id()], which
##' may differ in structure from the internal lookup result depending on the
##' queried names and the response from WoRMS.
##'
##' @details
##' Using the internal `species_info` table provides a fast offline lookup, but
##' only for names included in that table. Using `use_worrms = TRUE` allows
##' direct lookup from WoRMS, but requires the \pkg{worrms} package to be
##' installed and may depend on internet access.
##'
##' @examples
##' get_aphia("Gadus morhua")
##'
##' get_aphia(c("Gadus morhua", "Melanogrammus aeglefinus"))
##'
##' \dontrun{
##' get_aphia("Gadus morhua", use_worrms = TRUE)
##' }
##'
##' @seealso [worrms::wm_name2id()]
##' @export
get_aphia <- function(species, use_worrms = FALSE) {

  if (isTRUE(use_worrms)) {

    if (!requireNamespace("worrms", quietly = TRUE)) {
      stop("Package 'worrms' is required to get the aphia ID from a species name. Please install it or use the species_info table to get the aphia ID (use_worrms = FALSE).")
    }

    return(worrms::wm_name2id(species))

  } else {

    ind <- match(species, species_info$ScientificName_WoRMS)

    if (any(is.na(ind))) stop("At last one latin name not found in species_info table. Please check your input or try using use_worrms = TRUE.")

    return(species_info$WoRMS_AphiaID[ind])

  }
}



##' Get scientific names from WoRMS AphiaIDs
##'
##' @description
##' Retrieves scientific names for one or more WoRMS AphiaIDs. By default,
##' the function matches AphiaIDs against the internal `species_info` table.
##' Optionally, it can query WoRMS directly via the \pkg{worrms} package.
##'
##' @param aphia A vector of WoRMS AphiaIDs.
##' @param use_worrms Logical; if `TRUE`, scientific names are retrieved using
##'   [worrms::wm_id2name()]. If `FALSE` (default), AphiaIDs are matched against
##'   the internal `species_info` table.
##'
##' @return
##' If `use_worrms = FALSE`, a character vector of scientific names with the
##' same length and order as `x`. AphiaIDs not found in `species_info` return
##' `NA`, unless `x` has length 0, in which case an error is thrown.
##'
##' If `use_worrms = TRUE`, the value returned by [worrms::wm_id2name()], which
##' may differ in structure depending on the queried AphiaIDs and the response
##' from WoRMS.
##'
##' @details
##' Using the internal `species_info` table provides a fast offline lookup, but
##' only for AphiaIDs included in that table. Using `use_worrms = TRUE` allows
##' direct lookup from WoRMS, but requires the \pkg{worrms} package to be
##' installed and may depend on internet access.
##'
##' @examples
##' get_latin(126436)
##'
##' get_latin(c(126436, 126437))
##'
##' \dontrun{
##' get_latin(126436, use_worrms = TRUE)
##' }
##'
##' @seealso [worrms::wm_id2name()]
##' @export
get_latin <- function(aphia, use_worrms = FALSE) {

  if (isTRUE(use_worrms)) {

    if (!requireNamespace("worrms", quietly = TRUE)) {
      stop("Package 'worrms' is required to get the latin name from an aphia ID. Please install it or use the species_info table to get the latin name (use_worrms = FALSE).")
    }

    return(worrms::wm_id2name(aphia))

  } else {

    ind <- match(aphia, species_info$WoRMS_AphiaID)

    if (any(is.na(ind))) stop("At last one aphia ID not found in species_info table. Please check your input or try using use_worrms = TRUE.")

    return(species_info$ScientificName_WoRMS[ind])

  }
}




##' Add projected coordinates
##'
##' Adds projected coordinates `X` and `Y` to a data frame with longitude and
##' latitude, or the reverse: longitude and latitude to a data frame with
##' projected `X` and `Y`, e.g. a prediction grid built in kilometres with
##' [make_survey_grid()].  Spatial models and distance-based grid operations
##' need projected coordinates, in which a distance is the same in all
##' directions.
##'
##' @param d A data frame, or a `datras_raw` object, in which case the
##'   coordinates are added to `HH`.
##' @param crs Coordinate reference system of `X` and `Y`, as accepted by
##'   [sf::st_crs()]. Default 3035, the ETRS89 Lambert azimuthal equal-area
##'   projection for Europe.
##' @param units Units of `X` and `Y`: `"km"` (default) or `"m"`.
##' @param lon,lat Names of the longitude and latitude columns (decimal
##'   degrees, WGS84).
##' @param xy Names of the projected coordinate columns. Default
##'   `c("X", "Y")`, as in the output of [make_survey_grid()].
##' @param inverse Logical. If `FALSE` (default), `X` and `Y` are computed from
##'   longitude and latitude. If `TRUE`, longitude and latitude are computed
##'   from `X` and `Y`.
##'
##' @details
##' Rows with missing coordinates get `NA`.  Existing columns of the same
##' names are overwritten.
##'
##' @return `d` with the coordinate columns added.
##'
##' @seealso [make_survey_grid()], [add_bathymetry()]
##'
##' @examples
##' if (requireNamespace("sf", quietly = TRUE)) {
##'   x <- add_xy(dab)
##'   head(x[["HH"]][, c("lon", "lat", "X", "Y")])
##'
##'   ## A 10 km grid, with longitude and latitude for each node
##'   grid <- make_survey_grid(x[["HH"]]$X, x[["HH"]]$Y, resolution = 10)
##'   grid <- add_xy(grid, inverse = TRUE)
##'   head(grid)
##' }
##'
##' @export
add_xy <- function(d,
                   crs = 3035,
                   units = c("km", "m"),
                   lon = "lon",
                   lat = "lat",
                   xy = c("X", "Y"),
                   inverse = FALSE) {

  if (!requireNamespace("sf", quietly = TRUE)) {
    stop("Package 'sf' is required for add_xy(). Install with install.packages('sf').")
  }
  units <- match.arg(units)
  scale <- if (units == "km") 1000 else 1

  if (inherits(d, "datras_raw") || inherits(d, "DATRASraw")) {
    d[["HH"]] <- add_xy(d[["HH"]], crs = crs, units = units, lon = lon,
                        lat = lat, xy = xy, inverse = inverse)
    return(d)
  }

  from <- if (inverse) xy else c(lon, lat)
  to <- if (inverse) c(lon, lat) else xy
  if (!all(from %in% names(d))) {
    stop("d must have the columns '", from[1], "' and '", from[2], "'.")
  }

  a <- as.numeric(d[[from[1]]])
  b <- as.numeric(d[[from[2]]])
  ok <- is.finite(a) & is.finite(b)
  out <- matrix(NA_real_, nrow = nrow(d), ncol = 2)

  if (any(ok)) {
    if (inverse) {
      pts <- sf::st_as_sf(data.frame(a = a[ok] * scale, b = b[ok] * scale),
                          coords = c("a", "b"), crs = sf::st_crs(crs))
      out[ok, ] <- sf::st_coordinates(sf::st_transform(pts, 4326))
    } else {
      pts <- sf::st_as_sf(data.frame(a = a[ok], b = b[ok]),
                          coords = c("a", "b"), crs = 4326)
      out[ok, ] <- sf::st_coordinates(sf::st_transform(pts, sf::st_crs(crs))) / scale
    }
  }

  d[[to[1]]] <- out[, 1]
  d[[to[2]]] <- out[, 2]
  d
}


##' Make a regular prediction grid from coordinate vectors
##'
##' Creates an equally spaced grid covering the range of the supplied
##' coordinates.  Works with any coordinate system (UTM metres, UTM
##' kilometres, lon/lat degrees, etc.) - \code{resolution} and the
##' coordinates must simply be in the same units.  The grid origin is
##' snapped down to the nearest \code{resolution} multiple below each
##' coordinate minimum.  Optionally repeats the spatial grid for every
##' element of \code{time}, adding a \code{year} column.  Optionally
##' removes grid nodes that are farther than \code{max_dist} from any
##' observation (requires the \pkg{RANN} package), and fills gaps in the
##' remaining footprint with \code{fill_gaps}.
##'
##' @param x Numeric vector of X coordinates (any units).
##' @param y Numeric vector of Y coordinates (same units as \code{x}).
##' @param resolution Step size between grid nodes, in the same units as
##'   \code{x} and \code{y}.
##' @param max_dist Optional distance threshold in the same units as
##'   \code{x} and \code{y}.  Grid nodes whose nearest observation is
##'   farther than \code{max_dist} are dropped.  Uses a k-d tree via
##'   \pkg{RANN} for efficiency.
##' @param time Optional vector of time values (e.g. \code{1990:2000}).
##'   When supplied the spatial grid is crossed with \code{time} and a
##'   \code{year} column is added.
##' @param fill_gaps Optional distance in the same units as \code{x} and
##'   \code{y}, used together with \code{max_dist}.  Holes and bays in the
##'   footprint that are narrower than about \code{2 * fill_gaps} are filled,
##'   without extending the outer edge of the footprint.  See Details.
##'
##' @details
##' With \code{max_dist} alone, the grid keeps the nodes within
##' \code{max_dist} of an observation.  Where hauls are farther than
##' \code{2 * max_dist} apart, this leaves holes inside the survey area and
##' notches along its edge, although the survey covers the area between
##' them.  \code{fill_gaps} closes these: the footprint is first grown by
##' \code{max_dist + fill_gaps} around each observation and then shrunk by
##' \code{fill_gaps} again (a morphological closing).  Gaps narrower than
##' about \code{2 * fill_gaps} disappear, while the outer edge stays at
##' \code{max_dist} from the outermost observations.  Nodes kept by
##' \code{max_dist} are always kept.
##'
##' The closing is computed on the grid nodes, so it is accurate to about one
##' \code{resolution}.  Distances are measured in the units of the
##' coordinates; in lon/lat degrees a degree of longitude is shorter than a
##' degree of latitude, so project the coordinates first (e.g. with
##' [add_xy()]) when distances should be equal in all directions.
##'
##' @return A data.frame with columns \code{X}, \code{Y}, and (if
##'   \code{time} is supplied) \code{year}.
##'
##' @seealso [add_grid_support()] to flag the grid nodes covered by the
##'   hauls of each year, [add_bathymetry()] to add depth.
##'
##' @examples
##' trawls <- unique(dab[["HH"]][, c("lon", "lat")])
##' if (requireNamespace("RANN", quietly = TRUE)) {
##'   grid <- make_survey_grid(trawls$lon, trawls$lat, resolution = 0.1,
##'                            max_dist = 0.2)
##'   grid_filled <- make_survey_grid(trawls$lon, trawls$lat, resolution = 0.1,
##'                                   max_dist = 0.2, fill_gaps = 0.3)
##'   c(nrow(grid), nrow(grid_filled))
##' }
##'
##' @export
make_survey_grid <- function(x, y, resolution, max_dist = NULL, time = NULL,
                             fill_gaps = NULL) {
  if (!is.null(fill_gaps) && is.null(max_dist)) {
    stop("fill_gaps requires max_dist.")
  }

  snap <- function(v) resolution * floor(v / resolution)
  xs <- seq(snap(min(x, na.rm = TRUE)), max(x, na.rm = TRUE), by = resolution)
  ys <- seq(snap(min(y, na.rm = TRUE)), max(y, na.rm = TRUE), by = resolution)
  grid <- expand.grid(X = xs, Y = ys)

  if (!is.null(max_dist)) {
    keep <- .grid_coverage(grid$X, grid$Y, x, y, resolution = resolution,
                           max_dist = max_dist, fill_gaps = fill_gaps)
    grid <- grid[keep, ]
    rownames(grid) <- NULL
  }

  if (!is.null(time)) {
    grid <- merge(grid, data.frame(year = time), by = NULL)
  }

  grid
}


##' Flag grid nodes covered by the hauls of each year
##'
##' Adds two columns to a prediction grid from [make_survey_grid()] that show
##' where the survey actually sampled: `supported`, whether the hauls of a
##' year (and its neighbouring years) cover a node, and `coverage`, the share
##' of years in which a node is covered.  Predictions in nodes without
##' support are extrapolations.
##'
##' A node is covered by a set of hauls when it lies within `max_dist` of one
##' of them, after filling gaps with `fill_gaps`, exactly as in
##' [make_survey_grid()].
##'
##' @param grid A data frame with columns `X` and `Y` on a regular grid, and
##'   optionally `year` and a depth column, e.g. from [make_survey_grid()] and
##'   [add_bathymetry()].
##' @param x,y Numeric vectors of haul coordinates, in the units of the grid.
##' @param time Vector of haul years, the same length as `x`.
##' @param max_dist,fill_gaps Distances as in [make_survey_grid()].
##' @param window Non-negative number. A node is `supported` in a year when
##'   hauls from years at most `window` away cover it. Default 1: the year
##'   itself and the years before and after.
##' @param resolution Grid spacing. If `NULL` (default), taken from the
##'   spacing of `grid`.
##' @param by Optional vector the same length as `x`, e.g. the quarter of each
##'   haul. The columns are then computed separately for the hauls of each
##'   value, and named with the value as suffix (e.g. `coverage_1`,
##'   `coverage_3`). Hauls with `NA` in `by` are not used.
##' @param depth Optional numeric vector of haul depths, the same length as
##'   `x`. When given, the column `in_depth_range` is added, whether the depth
##'   of the node (column `depth_col`) lies within the depth range of the
##'   hauls, and `supported` also requires it. If none of the hauls (of a
##'   group of `by`) has a depth, the range is unknown and `in_depth_range` is
##'   `FALSE` for all nodes, with a warning.
##' @param depth_probs Probabilities of [stats::quantile()] for the depth
##'   range. Default `c(0, 1)`: from the shallowest to the deepest haul.
##' @param depth_col Name of the depth column of `grid`. Default `"Depth"`.
##' @param min_coverage Optional number between 0 and 1. When given,
##'   `supported` also requires `coverage >= min_coverage`, e.g. to keep the
##'   nodes the survey covers regularly.
##' @param depth_tol Optional positive number for the local depth support.
##'   When given (requires `depth`), the columns `local_depth_hauls`, the
##'   number of hauls within `max_dist` of a node whose depth lies within a
##'   factor of `1 + depth_tol` of the depth of the node, and
##'   `local_depth_ok`, whether this is at least `min_hauls`, are added, and
##'   `supported` also requires `local_depth_ok`. E.g. `depth_tol = 0.35`:
##'   hauls at 74-135 m support a node at 100 m.
##' @param min_hauls Minimum number of hauls at a similar depth for
##'   `local_depth_ok`. Default 1. Only used with `depth_tol`.
##'
##' @details
##' `coverage` is computed per node from the hauls of each year alone,
##' without `window`.  The years counted are those in `grid$year` when the
##' grid has a `year` column, so that years without hauls count as not
##' covered, and those in `time` otherwise (with `by`, those of the hauls of
##' each value).
##'
##' Surveys sampled in several quarters usually cover different areas in
##' each.  Use `by` with the quarter of the hauls, or run the function per
##' quarter (see the examples).  With `by`, only the columns by value are
##' added; call the function once more without `by` for the columns of all
##' hauls together.
##'
##' The depth range (`depth`) is that of all hauls, so a node can lie within
##' it although the hauls near it are all much deeper or shallower, e.g. a
##' narrow coastal slope next to a deep trench that is fished only in the
##' trench.  A model with a depth effect then predicts for this slope from
##' hauls elsewhere at that depth, without hauls nearby that confirm it.
##' `depth_tol` flags such nodes: a node is only supported when at least
##' `min_hauls` hauls within `max_dist` were taken at a similar depth.  The
##' depths are compared on the log scale, so the tolerance is relative, and
##' the hauls of all years (of a group of `by`) count, without `window` and
##' `fill_gaps`.  Hauls or nodes without depth do not count.
##'
##' @return `grid` with the columns `in_depth_range` (logical; only when
##'   `depth` is given), `local_depth_hauls` (integer) and `local_depth_ok`
##'   (logical; both only when `depth_tol` is given), `supported` (logical;
##'   only when `grid` has a `year` column, otherwise coverage by all hauls)
##'   and `coverage` (numeric between 0 and 1) added, with a suffix for each
##'   value of `by` when given.
##'
##' @seealso [make_survey_grid()], [add_grid_occupancy()]
##'
##' @examples
##' if (requireNamespace("RANN", quietly = TRUE)) {
##'   hh <- dab[["HH"]]
##'   hh <- hh[!is.na(hh$lon) & !is.na(hh$lat), ]
##'   years <- as.numeric(as.character(hh$Year))
##'   grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2,
##'                            max_dist = 0.3, time = sort(unique(years)))
##'
##'   ## One quarter
##'   q1 <- hh$Quarter == "1"
##'   g1 <- add_grid_support(grid, hh$lon[q1], hh$lat[q1], years[q1],
##'                          max_dist = 0.3)
##'   table(g1$supported, g1$year)
##'
##'   ## Nodes covered in at least a quarter of the years
##'   core <- g1[g1$coverage >= 0.25, ]
##'
##'   ## Each quarter, without years: nodes covered in at least a quarter of
##'   ## the years and within the 1-99 % depth range of the hauls
##'   nodes <- unique(grid[, c("X", "Y")])
##'   nodes$Depth <- 20 + 30 * (nodes$X - min(nodes$X)) / diff(range(nodes$X))
##'   gq <- add_grid_support(nodes, hh$lon, hh$lat, years, max_dist = 0.3,
##'                          by = hh$Quarter, depth = hh$Depth,
##'                          depth_probs = c(0.01, 0.99), min_coverage = 0.25)
##'   head(gq)
##'
##'   ## Also require at least 3 hauls within 0.3 degrees at a depth within
##'   ## 35 % of the depth of the node
##'   gl <- add_grid_support(nodes, hh$lon, hh$lat, years, max_dist = 0.3,
##'                          by = hh$Quarter, depth = hh$Depth,
##'                          depth_tol = 0.35, min_hauls = 3)
##'   table(gl$local_depth_ok_1)
##' }
##'
##' @export
add_grid_support <- function(grid, x, y, time, max_dist, fill_gaps = NULL,
                             window = 1, resolution = NULL, by = NULL,
                             depth = NULL, depth_probs = c(0, 1),
                             depth_col = "Depth", min_coverage = NULL,
                             depth_tol = NULL, min_hauls = 1) {
  if (!all(c("X", "Y") %in% names(grid))) stop("grid must have columns X and Y.")
  if (length(y) != length(x) || length(time) != length(x)) {
    stop("x, y and time must have the same length.")
  }
  if (!is.numeric(window) || length(window) != 1 || window < 0) {
    stop("window must be a single non-negative number.")
  }
  if (!is.null(by) && length(by) != length(x)) {
    stop("by must have the same length as x.")
  }
  if (!is.null(depth)) {
    if (length(depth) != length(x)) stop("depth must have the same length as x.")
    if (!depth_col %in% names(grid)) stop("grid must have the column '", depth_col, "'.")
  }
  if (!is.null(min_coverage) &&
      (!is.numeric(min_coverage) || length(min_coverage) != 1 ||
       min_coverage < 0 || min_coverage > 1)) {
    stop("min_coverage must be a single number between 0 and 1.")
  }
  if (!is.null(depth_tol)) {
    if (is.null(depth)) stop("depth_tol requires depth.")
    if (!is.numeric(depth_tol) || length(depth_tol) != 1 || is.na(depth_tol) ||
        depth_tol <= 0) {
      stop("depth_tol must be a single positive number.")
    }
    if (!is.numeric(min_hauls) || length(min_hauls) != 1 || is.na(min_hauls) ||
        min_hauls < 1) {
      stop("min_hauls must be a single number of at least 1.")
    }
  }
  time <- as.numeric(as.character(time))

  nodes <- unique(grid[, c("X", "Y")])
  if (is.null(resolution)) resolution <- .grid_resolution(nodes)
  node_of <- match(paste(grid$X, grid$Y), paste(nodes$X, nodes$Y))

  has_year <- "year" %in% names(grid)
  gy <- if (has_year) as.numeric(as.character(grid$year)) else NULL

  covered <- function(sel) {
    if (!any(sel)) return(rep(FALSE, nrow(nodes)))
    .grid_coverage(nodes$X, nodes$Y, x[sel], y[sel], resolution = resolution,
                   max_dist = max_dist, fill_gaps = fill_gaps)
  }

  ## the columns for the hauls 'use'
  support <- function(use, label = NULL) {
    years <- if (has_year) sort(unique(gy)) else sort(unique(time[use & !is.na(time)]))
    by_year <- vapply(years, function(yr) covered(use & !is.na(time) & time == yr),
                      logical(nrow(nodes)))
    by_year <- matrix(by_year, nrow = nrow(nodes))
    coverage <- if (length(years) > 0) rowMeans(by_year)[node_of] else
      rep(0, nrow(grid))

    if (has_year) {
      sup <- vapply(years, function(yr) {
        covered(use & !is.na(time) & abs(time - yr) <= window)
      }, logical(nrow(nodes)))
      sup <- matrix(sup, nrow = nrow(nodes))
      supported <- sup[cbind(node_of, match(gy, years))]
    } else {
      supported <- covered(use)[node_of]
    }
    if (!is.null(min_coverage)) supported <- supported & coverage >= min_coverage

    out <- list()
    if (!is.null(depth)) {
      out$in_depth_range <- .in_depth_range(grid[[depth_col]], depth[use],
                                            depth_probs, label)
      supported <- supported & out$in_depth_range
    }
    if (!is.null(depth_tol)) {
      n_local <- .local_depth_hauls(nodes$X, nodes$Y, grid[[depth_col]],
                                    node_of, x[use], y[use], depth[use],
                                    max_dist, depth_tol, resolution)
      out$local_depth_hauls <- n_local
      out$local_depth_ok <- n_local >= min_hauls
      supported <- supported & out$local_depth_ok
    }
    out$supported <- supported
    out$coverage <- coverage
    out
  }

  if (is.null(by)) {
    res <- support(rep(TRUE, length(x)))
  } else {
    res <- list()
    for (v in sort(unique(by[!is.na(by)]))) {
      r <- support(!is.na(by) & by == v, label = paste0("by = ", v))
      names(r) <- paste0(names(r), "_", v)
      res <- c(res, r)
    }
  }
  grid <- grid[, setdiff(names(grid), names(res)), drop = FALSE]
  grid[names(res)] <- res
  grid
}


## Number of hauls within max_dist of each grid row whose depth lies within a
## factor of 1 + depth_tol of the depth of the row (gd). The grid is regular,
## so at most about (2 max_dist / resolution + 2)^2 nodes lie within max_dist
## of a haul: the search goes from the hauls to the nodes (nx, ny), which
## keeps the index matrix small. node_of maps the rows to the nodes; the
## depths are compared per row, since a grid with a year column repeats the
## nodes.
.local_depth_hauls <- function(nx, ny, gd, node_of, hx, hy, hd, max_dist,
                               depth_tol, resolution) {
  if (!requireNamespace("RANN", quietly = TRUE))
    stop("Package 'RANN' is required for depth_tol. Install with install.packages('RANN').")
  n <- rep(0L, length(gd))
  ok <- !is.na(hx) & !is.na(hy) & !is.na(hd) & hd > 0
  if (!any(ok) || length(nx) == 0) return(n)
  k <- min(length(nx), ceiling((2 * max_dist / resolution + 2)^2))
  nn <- RANN::nn2(data = cbind(nx, ny), query = cbind(hx[ok], hy[ok]), k = k,
                  searchtype = "radius", radius = max_dist)
  ## pairs of haul and node within max_dist
  idx <- nn$nn.idx
  hit <- idx > 0
  pair_node <- idx[hit]
  pair_ld <- log(hd[ok])[row(idx)[hit]]
  ## per row: the pairs of its node with a similar depth
  rows <- which(!is.na(gd) & gd > 0)
  if (length(rows) == 0 || length(pair_node) == 0) return(n)
  by_node <- split(pair_ld, factor(pair_node, levels = seq_along(nx)))
  tol <- log1p(depth_tol) + 1e-12
  ## each combination of node and depth once (a year column repeats them)
  key <- paste(node_of[rows], gd[rows])
  first <- rows[!duplicated(key)]
  cnt <- vapply(first, function(r) {
    sum(abs(by_node[[node_of[r]]] - log(gd[r])) <= tol)
  }, integer(1))
  n[rows] <- cnt[match(key, key[!duplicated(key)])]
  n
}


## Whether the node depths gd lie within the quantiles depth_probs of the haul
## depths. Without any haul depth the range is unknown: FALSE everywhere, with
## a warning, rather than NA (grid[grid$supported, ] would give rows of NA).
.in_depth_range <- function(gd, depth, depth_probs, label = NULL) {
  if (all(is.na(depth))) {
    warning("No haul depths", if (!is.null(label)) paste0(" (", label, ")"),
            ": the depth range is unknown, so 'in_depth_range' is FALSE for ",
            "all nodes.", call. = FALSE)
    return(rep(FALSE, length(gd)))
  }
  r <- stats::quantile(depth, depth_probs, na.rm = TRUE, names = FALSE)
  !is.na(gd) & gd >= r[1] & gd <= r[2]
}


##' Flag grid nodes near the hauls with catch
##'
##' Adds columns to a prediction grid that show where a species occurs:
##' `occupied_years`, the number of years with a positive haul within
##' `max_dist` of a node, and `occupied`, whether this is at least
##' `min_years` and the node lies within the depth range of the positive
##' hauls.  Predictions far from any positive haul are near zero but very
##' uncertain, and with few positive hauls an isolated haul can create a patch
##' of high density with a wide interval; restricting the prediction grid to
##' the occupied nodes avoids both.
##'
##' @param grid A data frame with the columns named by `coords`, and
##'   optionally `year` and a depth column, e.g. from [make_survey_grid()]
##'   and [add_bathymetry()].
##' @param x,y Numeric vectors of the coordinates of the positive hauls, in
##'   the units of `coords`.
##' @param time Vector of haul years, the same length as `x`. If `NULL`, all
##'   hauls count as one year.
##' @param max_dist Distance, in the units of `coords`, within which a
##'   positive haul occupies a node.
##' @param min_years Minimum number of years with a positive haul within
##'   `max_dist` for a node to be `occupied`. Default 1.
##' @param depth Optional numeric vector of the depths of the positive hauls,
##'   the same length as `x`. When given, `occupied` also requires the depth
##'   of the node (column `depth_col`) to lie within the range of `depth`. If
##'   all of `depth` are `NA`, the range is unknown and `in_depth_range` and
##'   `occupied` are `FALSE` for all nodes, with a warning.
##' @param depth_probs Probabilities of [stats::quantile()] for the depth
##'   range. Default `c(0, 1)`: from the shallowest to the deepest positive
##'   haul.
##' @param depth_col Name of the depth column of `grid`. Default `"Depth"`.
##' @param coords Names of the coordinate columns of `grid`. Default
##'   `c("X", "Y")`, as from [add_xy()].
##' @param fill_gaps,resolution As in [add_grid_support()].
##'
##' @details
##' Distances are measured in the units of `coords`.  With
##' `coords = c("lon", "lat")` they are in degrees, in which a degree of
##' longitude is shorter than a degree of latitude; project the coordinates
##' first (e.g. with [add_xy()]) when distances should be equal in all
##' directions.  Hauls with missing coordinates are ignored.
##'
##' When `grid` has a `year` column, `occupied_years` and `occupied` are the
##' same for all years of a node.
##'
##' @return `grid` with the columns `occupied_years` (integer),
##'   `in_depth_range` (logical; only when `depth` is given) and `occupied`
##'   (logical) added.
##'
##' @seealso [add_grid_support()] for the coverage by all hauls,
##'   [get_grid_distance()], [make_survey_grid()]
##'
##' @examples
##' if (requireNamespace("RANN", quietly = TRUE)) {
##'   x <- add_total_numbers_by_haul(dab)
##'   hh <- x[["HH"]]
##'   grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2, max_dist = 0.3)
##'
##'   ## nodes within 0.5 degrees of positive hauls from at least 2 years
##'   pos <- hh[rowSums(as.matrix(hh$HaulN)) > 0, ]
##'   grid <- add_grid_occupancy(grid, pos$lon, pos$lat, pos$Year,
##'                              max_dist = 0.5, min_years = 2)
##'   table(grid$occupied_years)
##'   grid <- grid[grid$occupied, ]
##' }
##'
##' @export
add_grid_occupancy <- function(grid, x, y, time = NULL, max_dist,
                               min_years = 1, depth = NULL,
                               depth_probs = c(0, 1), depth_col = "Depth",
                               coords = c("X", "Y"), fill_gaps = NULL,
                               resolution = NULL) {
  if (!all(coords %in% names(grid))) {
    stop("grid must have the columns '", coords[1], "' and '", coords[2], "'.")
  }
  if (length(y) != length(x)) stop("x and y must have the same length.")
  if (is.null(time)) time <- rep(1, length(x))
  if (length(time) != length(x)) stop("x, y and time must have the same length.")
  if (!is.numeric(min_years) || length(min_years) != 1 || min_years < 0) {
    stop("min_years must be a single non-negative number.")
  }
  if (!is.null(depth)) {
    if (length(depth) != length(x)) stop("x, y and depth must have the same length.")
    if (!depth_col %in% names(grid)) stop("grid must have the column '", depth_col, "'.")
  }
  time <- as.character(time)

  gx <- grid[[coords[1]]]
  gy <- grid[[coords[2]]]
  nodes <- unique(data.frame(X = gx, Y = gy))
  if (is.null(resolution) && !is.null(fill_gaps)) {
    resolution <- .grid_resolution(nodes)
  }
  node_of <- match(paste(gx, gy), paste(nodes$X, nodes$Y))

  years <- sort(unique(time[!is.na(time)]))
  n_years <- integer(nrow(nodes))
  for (yr in years) {
    sel <- !is.na(time) & time == yr
    n_years <- n_years + .grid_coverage(nodes$X, nodes$Y, x[sel], y[sel],
                                        resolution = resolution,
                                        max_dist = max_dist,
                                        fill_gaps = fill_gaps)
  }
  grid$occupied_years <- as.integer(n_years[node_of])
  grid$occupied <- grid$occupied_years >= min_years

  if (!is.null(depth)) {
    grid$in_depth_range <- .in_depth_range(grid[[depth_col]], depth,
                                           depth_probs)
    grid$occupied <- grid$occupied & grid$in_depth_range
  }

  new <- intersect(c("occupied_years", "in_depth_range", "occupied"), names(grid))
  grid[, c(setdiff(names(grid), new), new)]
}


##' Distance from hauls to the nearest grid node
##'
##' Returns, for each haul, the distance to the nearest node of a prediction
##' grid, e.g. to fit a model only to the hauls near the area of prediction.
##' Hauls far from it add zeros that pull the spatial field down without
##' informing the prediction.
##'
##' @param x,y Numeric vectors of haul coordinates, in the units of `coords`.
##' @param grid A data frame with the columns named by `coords`.
##' @param coords Names of the coordinate columns of `grid`. Default
##'   `c("X", "Y")`, as from [add_xy()].
##'
##' @return A numeric vector of distances, in the units of the coordinates,
##'   the same length as `x`; `NA` for hauls with missing coordinates.
##'
##' @seealso [add_grid_occupancy()], [make_survey_grid()]
##'
##' @examples
##' if (requireNamespace("RANN", quietly = TRUE)) {
##'   hh <- dab[["HH"]]
##'   grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.2, max_dist = 0.3)
##'   grid <- grid[grid$Y > 55, ]
##'
##'   ## hauls within 0.5 degrees of the grid
##'   d <- get_grid_distance(hh$lon, hh$lat, grid)
##'   x <- subset(dab, haul.id %in% hh$haul.id[d <= 0.5])
##' }
##'
##' @export
get_grid_distance <- function(x, y, grid, coords = c("X", "Y")) {
  if (!requireNamespace("RANN", quietly = TRUE)) {
    stop("Package 'RANN' is required for get_grid_distance(). Install with install.packages('RANN').")
  }
  if (length(y) != length(x)) stop("x and y must have the same length.")
  if (!all(coords %in% names(grid))) {
    stop("grid must have the columns '", coords[1], "' and '", coords[2], "'.")
  }
  nodes <- unique(stats::na.omit(cbind(grid[[coords[1]]], grid[[coords[2]]])))
  if (nrow(nodes) == 0) stop("grid has no nodes with coordinates.")

  out <- rep(NA_real_, length(x))
  ok <- is.finite(x) & is.finite(y)
  if (any(ok)) {
    out[ok] <- RANN::nn2(data = nodes, query = cbind(x[ok], y[ok]),
                         k = 1L)$nn.dists[, 1L]
  }
  out
}




## Internal functions ------------------------------------------------------------

## Which of the nodes (gx, gy) are within max_dist of an observation (ox, oy),
## after closing gaps narrower than about 2 * fill_gaps. The plain max_dist
## test is made on the nodes themselves, so that fill_gaps = NULL gives exactly
## the nearest-neighbour filter. The closing (grow by max_dist + fill_gaps,
## shrink by fill_gaps) is made on a regular lattice through the nodes, padded
## so that the grown footprint is surrounded by empty cells.
.grid_coverage <- function(gx, gy, ox, oy, resolution, max_dist,
                           fill_gaps = NULL) {
  if (!requireNamespace("RANN", quietly = TRUE))
    stop("Package 'RANN' is required for max_dist filtering. Install with install.packages('RANN').")

  obs <- unique(stats::na.omit(cbind(ox, oy)))
  if (nrow(obs) == 0) return(rep(FALSE, length(gx)))
  nodes <- cbind(gx, gy)

  d_obs <- RANN::nn2(data = obs, query = nodes, k = 1L)$nn.dists[, 1L]
  keep <- d_obs <= max_dist
  if (is.null(fill_gaps) || fill_gaps <= 0) return(keep)

  ## Lattice through the nodes, extending beyond the nodes and the
  ## observations by more than the grown footprint
  pad <- max_dist + 2 * fill_gaps + 2 * resolution
  axis <- function(g, o) {
    lo <- min(c(g, o)) - pad
    hi <- max(c(g, o)) + pad
    g0 <- min(g)
    n_lo <- ceiling((g0 - lo) / resolution)
    n_hi <- ceiling((hi - g0) / resolution)
    g0 + (-n_lo:n_hi) * resolution
  }
  lx <- axis(gx, obs[, 1])
  ly <- axis(gy, obs[, 2])
  lat <- as.matrix(expand.grid(X = lx, Y = ly))

  grown <- RANN::nn2(data = obs, query = lat, k = 1L)$nn.dists[, 1L] <=
    max_dist + fill_gaps
  closed <- rep(FALSE, nrow(lat))
  if (any(grown)) {
    d_out <- RANN::nn2(data = lat[!grown, , drop = FALSE],
                       query = lat[grown, , drop = FALSE], k = 1L)$nn.dists[, 1L]
    ## The edge of the grown footprint lies about half a cell before the
    ## nearest cell outside it
    closed[grown] <- d_out > fill_gaps + resolution / 2
  }

  ## Lattice cell of each node
  ix <- round((gx - lx[1]) / resolution) + 1L
  iy <- round((gy - ly[1]) / resolution) + 1L
  keep | closed[ix + (iy - 1L) * length(lx)]
}


## Spacing of a regular grid, from the distinct X and Y values.
.grid_resolution <- function(nodes) {
  d <- c(diff(sort(unique(nodes$X))), diff(sort(unique(nodes$Y))))
  d <- d[d > 0]
  if (length(d) == 0) stop("Cannot infer the grid resolution; please supply resolution.")
  min(d)
}

.format_code_table <- function(df) {
  cols <- lapply(seq_along(df), function(i) {
    nm <- names(df)[i]
    vals <- as.character(df[[i]])
    w <- max(nchar(nm), nchar(vals))
    flag <- if (i > 2) "-" else " "
    formatC(c(nm, vals), width = w, flag = flag)
  })
  rows <- do.call(paste, c(cols, list(sep = "  ")))
  paste(rows, collapse = "\n")
}

## Restore the numeric type of grouping columns. `HH` stores several of them as
## factors (`Year` in particular), and grouping carries that through to the
## result tables, where it makes plotting functions treat a continuous variable
## such as year as a category. Columns are only converted when every non-missing
## value parses as a number, so genuinely categorical groups (Survey, Gear) are
## left alone.
.restore_numeric_cols <- function(df, cols) {
  for (nm in intersect(cols, names(df))) {
    v <- df[[nm]]
    if (is.numeric(v)) next
    num <- suppressWarnings(as.numeric(as.character(v)))
    if (!any(is.na(num) & !is.na(v))) df[[nm]] <- num
  }
  df
}


## Exponent of the power of 1000 by which axis values should be divided so that
## tick labels stay short. Returns 0 when the values are small enough to print
## as they are.
.auto_scale_exponent <- function(values, threshold = 1e4) {
  v <- abs(values[is.finite(values)])
  v <- v[v > 0]
  if (length(v) == 0L) return(0L)
  mx <- max(v)
  if (mx < threshold) return(0L)
  as.integer(min(3 * floor(log10(mx) / 3), 12))
}


.colours_datrasextra_continuous <- function(n, rev = FALSE) {
  if (length(n) != 1L || is.na(n) || !is.numeric(n) || n < 1) {
    stop("`n` must be a single positive integer.", call. = FALSE)
  }
  n <- as.integer(n)

  anchors <- c(
    "#f0e2c0", # sand (low)
    "#A1C181", # soft algae
    "#4DAF7C", # sea green
    "#16A085", # turquoise-green
    "#117A8B", # teal
    "#0B3C5D" # deep ocean blue
    ## "#6D597A"  # dusk purple (high)
  )

  pal <- grDevices::colorRampPalette(anchors)(n)
  if (isTRUE(rev)) pal <- rev(pal)
  pal
}

.colours_datrasextra_discrete <- function(n, rev = FALSE) {
  if (length(n) != 1L || is.na(n) || !is.numeric(n) || n < 1) {
    stop("`n` must be a single positive integer.", call. = FALSE)
  }
  n <- as.integer(n)

  base_cols <- c(
    "#f0e2c0", # sand (low)
    "#A1C181",
    "#4DAF7C",
    "#16A085",
    "#117A8B",
    "#0B3C5D"
    ## "#6D597A"  # high
  )

  n_base <- length(base_cols)

  ## Categorical groups need colours that are separated in both hue and
  ## lightness, also under red-green colour vision deficiency. Taking the first
  ## `n` anchors returns neighbours on the ramp, so two or three groups end up
  ## nearly indistinguishable. Sampling the ramp at equally spaced CIE L*
  ## instead keeps the groups apart while preserving the light-to-dark order
  ## used by the sequential palette. The palest anchor marks the low end of that
  ## ramp and has too little contrast against a white background to work as a
  ## group colour, so it is only used when all anchors are needed.
  pal <- if (n == 1L) {
    base_cols[5L]
  } else if (n < n_base) {
    .sample_by_lightness(base_cols[-1L], n)
  } else {
    .sample_by_lightness(base_cols, n)
  }

  if (isTRUE(rev)) pal <- rev(pal)
  pal
}


## Pick `n` colours from the ramp through `cols`, equally spaced in CIE L*
## lightness rather than in ramp position. Returns colours from light to dark
## and always includes both endpoints.
.sample_by_lightness <- function(cols, n) {
  fine <- grDevices::colorRampPalette(cols)(256)
  lab <- grDevices::convertColor(t(grDevices::col2rgb(fine)) / 255,
                                 from = "sRGB", to = "Lab")
  lightness <- lab[, 1L]
  targets <- seq(max(lightness), min(lightness), length.out = n)
  fine[vapply(targets, function(z) which.min(abs(lightness - z)), integer(1))]
}


.add_class_datras <- function(x) {
  class(x) <- c("datras_raw", "DATRASraw")
  x
}


## Survey-year-quarters that have hauls in HH but no records at all in HL. A
## haul without HL records is read as an empty haul (zero catch), which is
## right for a single haul but not for a whole survey-year-quarter: there the
## length data are missing, e.g. test entries left in DATRAS
## (ices-tools-prod/icesDatras#59). Works on objects read with read_datras()
## and on the raw tables of a download, as it uses only Survey, Year and
## Quarter. Returns NULL when there is no HL table to check against.
.groups_without_hl <- function(x) {
  hh <- x[["HH"]]
  hl <- x[["HL"]]
  if (is.null(hh) || is.null(hl) || nrow(hh) == 0) return(NULL)

  key <- function(d) paste(d$Survey, d$Year, d$Quarter, sep = ":")
  k <- key(hh)
  miss <- !k %in% key(hl)
  if (!any(miss)) {
    return(data.frame(Survey = character(0), Year = integer(0),
                      Quarter = integer(0), n_hauls = integer(0)))
  }

  out <- unique(data.frame(Survey = as.character(hh$Survey[miss]),
                           Year = as.integer(as.character(hh$Year[miss])),
                           Quarter = as.integer(as.character(hh$Quarter[miss])),
                           stringsAsFactors = FALSE))
  out$n_hauls <- as.integer(table(k[miss])[paste(out$Survey, out$Year, out$Quarter, sep = ":")])
  out <- out[order(out$Survey, out$Year, out$Quarter), , drop = FALSE]
  rownames(out) <- NULL
  out
}


## One line per survey-year-quarter for messages and warnings.
.format_groups_without_hl <- function(g) {
  paste0("  ", g$Survey, " ", g$Year, " Q", g$Quarter, " (", g$n_hauls,
         ifelse(g$n_hauls == 1, " haul", " hauls"), ")", collapse = "\n")
}


.check_class_datras <- function(x, strict = FALSE) {
  if (strict) {
    stopifnot(inherits(x, "datras_raw"))
  } else {
    stopifnot(inherits(x, "datras_raw") || inherits(x, "DATRASraw"))
  }
}


##' @export
##' @method print datras_raw
print.datras_raw <- function(x, ...) {
  hh <- x[["HH"]]
  hl <- x[["HL"]]
  ca <- x[["CA"]]

  cat("Object of class 'datras_raw'\n")
  cat("===========================\n")
  cat("Number of hauls:", nrow(hh), "\n")

  ## species
  sp_tbl <- if (!is.null(hl) && nrow(hl) > 0) hl
             else if (!is.null(ca) && nrow(ca) > 0) ca
             else NULL
  if (!is.null(sp_tbl) && "Valid_Aphia" %in% names(sp_tbl)) {
    aphias <- unique(sp_tbl$Valid_Aphia[!is.na(sp_tbl$Valid_Aphia)])
    n_sp <- length(aphias)
  } else if (!is.null(sp_tbl) && "Species" %in% names(sp_tbl)) {
    n_sp <- nlevels(sp_tbl$Species)
    aphias <- character(0)
  } else {
    n_sp <- 0L
    aphias <- character(0)
  }
  if (n_sp == 1 && length(aphias) == 1 && !is.null(sp_tbl) && "Species" %in% names(sp_tbl)) {
    sp_name <- as.character(sp_tbl$Species[!is.na(sp_tbl$Species)][1])
    cat(sprintf("Number of species: %d [%s (%s)]\n",
                n_sp, sp_name, aphias[1]))
  } else {
    cat("Number of species:", n_sp, "\n")
  }

  ## surveys
  if ("Survey" %in% names(hh)) {
    survs <- levels(factor(as.character(hh$Survey)))
    n_survs <- length(survs)
    if (n_survs < 5) {
      cat(sprintf("Number of surveys: %d [%s]\n",
                  n_survs, paste(survs, collapse = ", ")))
    } else {
      cat("Number of surveys:", n_survs, "\n")
    }
  }

  ## gears
  if ("Gear" %in% names(hh)) {
    gears <- levels(factor(as.character(hh$Gear)))
    n_gears <- length(gears)
    if (n_gears < 5) {
      cat(sprintf("Number of gears: %d [%s]\n",
                  n_gears, paste(gears, collapse = ", ")))
    } else {
      cat("Number of gears:", n_gears, "\n")
    }
  }

  ## country
  if ("Country" %in% names(hh)) {
    cntrs <- levels(factor(as.character(hh$Country)))
    n_cntrs <- length(cntrs)
    if (n_cntrs < 5) {
      cat(sprintf("Number of countries: %d [%s]\n",
                  n_cntrs, paste(cntrs, collapse = ", ")))
    } else {
      cat("Number of countries:", n_cntrs, "\n")
    }
  }

  yrs <- sort(unique(as.integer(as.character(hh$Year))))
  cat("Years:", yrs[1], "-", yrs[length(yrs)], "\n")
  missing_yrs <- setdiff(seq(yrs[1], yrs[length(yrs)]), yrs)
  if (length(missing_yrs) > 0)
    cat("Missing years:", paste(missing_yrs, collapse = ", "), "\n")
  cat("Quarters:", paste(sort(unique(as.integer(as.character(hh$Quarter)))), collapse = " "), "\n")

  if ("lon" %in% names(hh) && "lat" %in% names(hh)) {
    lon_r <- round(range(hh$lon, na.rm = TRUE), 2)
    lat_r <- round(range(hh$lat, na.rm = TRUE), 2)
    cat("Longitude range:", lon_r[1], "-", lon_r[2], "deg\n")
    cat("Latitude range:", lat_r[1], "-", lat_r[2], "deg\n")
  }

  if ("Depth" %in% names(hh)) {
    d_r <- range(hh$Depth, na.rm = TRUE)
    cat("Depth range:", d_r[1], "-", d_r[2], "m\n")
  }

  numNa <- sum(is.na(hh$HaulDur))
  cat(paste("Haul duration:", paste(unique(range(hh$HaulDur, na.rm = TRUE)), collapse = " - "), "minutes"))
  if (numNa) { cat(" ("); cat(numNa, "NAs removed)") }
  cat("\n")

  if ("HaulVal" %in% names(hh)) {
    n_valid   <- sum(as.character(hh$HaulVal) == "V", na.rm = TRUE)
    n_invalid <- nrow(hh) - n_valid
    cat("Valid hauls:", n_valid)
    if (n_invalid > 0) cat(" (", n_invalid, " invalid)", sep = "")
    cat("\n")
  }

  sa_cols <- grep("SweptArea", names(hh), value = TRUE, ignore.case = TRUE)
  if (length(sa_cols) > 0) {
    v <- hh[[sa_cols[1]]]
    r <- signif(range(v, na.rm = TRUE), 3)
    sa_unit <- attr(x, "swept_area_unit")
    if (is.null(sa_unit)) sa_unit <- "km^2"
    cat("Swept area: ", r[1], " - ", r[2], " ", sa_unit, "\n", sep = "")
  }

  if (!is.null(hl) && nrow(hl) > 0 && "haul.id" %in% names(hl) && "haul.id" %in% names(hh)) {
    count_col <- if ("Count" %in% names(hl)) "Count" else if ("HLNoAtLngt" %in% names(hl)) "HLNoAtLngt" else NULL
    pos_ids <- if (!is.null(count_col)) {
      unique(hl$haul.id[!is.na(hl[[count_col]]) & hl[[count_col]] > 0])
    } else {
      unique(hl$haul.id)
    }
    n_nonzero <- sum(hh$haul.id %in% pos_ids)
    cat(sprintf("Hauls with catch: %d (zero catch: %d)\n",
                n_nonzero, nrow(hh) - n_nonzero))
  }

  hn_cols <- grep("^HaulN$|^HaulN\\.", names(hh), value = TRUE, perl = TRUE)
  if (length(hn_cols) > 0) {
    if (!is.null(colnames(hh[[hn_cols]]))) {
      cat("HaulN by length:", paste(colnames(hh[[hn_cols]]), collapse = ", "), "\n")
    } else {
      cat("HaulN present\n")
    }
  }

  hn_cols <- grep("^HaulWgt$|^HaulWgt\\.", names(hh), value = TRUE, perl = TRUE)
  if (length(hn_cols) > 0) {
    w_unit <- attr(x, "weight_unit")
    w_unit <- if (is.null(w_unit)) "" else paste0(" (", w_unit, ")")
    if (!is.null(colnames(hh[[hn_cols]]))) {
      cat("HaulWgt", w_unit, " by length: ",
          paste(colnames(hh[[hn_cols]]), collapse = ", "), "\n", sep = "")
    } else {
      cat("HaulWgt present", w_unit, "\n", sep = "")
    }
  }

  rpt <- attr(x, "outlier_report")
  if (!is.null(rpt)) {
    n_flagged <- length(attr(x, "outlier_hauls"))
    if (n_flagged > 0) {
      cat("Outlier check:", n_flagged, "flagged haul(s) -- see summary() for details.\n")
    } else {
      cat("Outlier check: no flagged hauls.\n")
    }
  }

  ext <- tryCatch(extraction(x), error = function(e) NULL)
  if (!is.null(ext) && nrow(ext) > 0) {
    cat("Extraction:", nrow(ext), "source(s)")
    if (any(!is.na(ext$extracted))) {
      r <- range(ext$extracted, na.rm = TRUE)
      cat(", extracted ", format(r[1], "%Y-%m-%d"), sep = "")
      if (format(r[1], "%Y-%m-%d") != format(r[2], "%Y-%m-%d"))
        cat(" to ", format(r[2], "%Y-%m-%d"), sep = "")
    }
    if (any(!is.na(ext$date_of_calculation))) {
      r <- range(ext$date_of_calculation, na.rm = TRUE)
      cat(", ICES calculation ", format(r[1], "%Y-%m-%d"), sep = "")
      if (r[1] != r[2]) cat(" to ", format(r[2], "%Y-%m-%d"), sep = "")
    }
    n_miss <- sum(is.na(ext$date_of_calculation))
    if (n_miss > 0) cat(" (", n_miss, " without a calculation date)", sep = "")
    cat("\n")
  }

  invisible(x)
}


##' @export
##' @method summary datras_raw
summary.datras_raw <- function(object, ...) {
  x  <- object
  hh <- x[["HH"]]
  hl <- x[["HL"]]

  print(x)

  cat("Number of hauls by year and quarter:\n")
  print(xtabs(~Year + Quarter, data = hh))

  cat("Haul duration:\n")
  print(summary(hh$HaulDur))

  base_hh <- c("RecordType","Survey","Quarter","Country","Ship","Gear","SweepLngt","GearEx",
                "DoorType","StNo","HaulNo","Year","Month","Day","TimeShot","DepthStratum",
                "HaulDur","DayNight","ShootLat","ShootLong","HaulLat","HaulLong","StatRec",
                "Depth","HaulVal","HydroStNo","StdSpecRecCode","BySpecRecCode","DataType",
                "Netopening","Rigging","Tickler","Distance","Warplngt","Warpdia","WarpDen",
                "DoorSurface","DoorWgt","DoorSpread","WingSpread","Buoyancy","KiteDim",
                "WgtGroundRope","TowDir","GroundSpeed","SpeedWater","SurCurDir","SurCurSpeed",
                "BotCurDir","BotCurSpeed","WindDir","WindSpeed","SwellDir","SwellHeight",
                "SurTemp","BotTemp","SurSal","BotSal","ThermoCline","ThClineDepth",
                "CodendMesh","SecchiDepth","Turbidity","TidePhase","TideSpeed","PelSampType",
                "MinTrawlDepth","MaxTrawlDepth","DateofCalculation","haul.id","abstime",
                "timeOfYear","TimeShotHour","lon","lat","Roundfish")
  added_hh <- setdiff(names(hh), base_hh)
  if (length(added_hh) > 0)
    cat("Extra columns in HH:", paste(added_hh, collapse = ", "), "\n")

  sp_ids <- if ("Valid_Aphia" %in% names(hl))
    sort(unique(hl$Valid_Aphia[!is.na(hl$Valid_Aphia)])) else integer(0)
  if (length(sp_ids) > 0) {
    cat("Species:\n")
    if ("Species" %in% names(hl)) {
      m <- match(sp_ids, hl$Valid_Aphia)
      sp_names <- as.character(hl$Species[m])
      cat(paste(paste0("  ", sp_names, " (AphiaID ", sp_ids, ")"), collapse = "\n"), "\n")
    } else {
      cat(paste0("  AphiaID ", sp_ids, collapse = "\n"), "\n")
    }
  }

  rpt <- attr(x, "outlier_report")
  if (!is.null(rpt)) {
    cat("---\nOutlier report:\n")
    n_invalid <- length(attr(x, "outlier_hauls_invalid"))
    n_extreme <- length(attr(x, "outlier_hauls_extreme"))
    n_all     <- length(attr(x, "outlier_hauls"))
    cat("  Flagged hauls:", n_all,
        paste0("(", n_invalid, " rule-based, ", n_extreme, " percentile-based)\n"))
    if (nrow(rpt) > 0) {
      tmp <- transform(rpt, n = 1L)
      tmp$severity <- ifelse(is.na(tmp$severity), "unknown", tmp$severity)
      tbl <- stats::aggregate(n ~ table + var + severity, data = tmp, FUN = sum)
      print(tbl, row.names = FALSE)
    }
  }

  ext <- tryCatch(extraction(x), error = function(e) NULL)
  if (!is.null(ext) && nrow(ext) > 0) {
    cat("---\nExtraction:\n")
    show <- ext[c("survey", "year", "quarter", "date_of_calculation",
                  "extracted", "source")]
    if (nrow(show) > 12) {
      print(utils::head(show, 12), row.names = FALSE)
      cat("  ... and", nrow(show) - 12, "further source(s);",
          "see extraction() for the full record.\n")
    } else {
      print(show, row.names = FALSE)
    }
  }

  invisible(x)
}


.map2bar <- function(value, midL, bar.x) {
    if (length(midL) > 1) {
        approx(midL, bar.x, xout = value, rule = 2)$y
    } else {
        midL
    }
}



.quarter2months <- function(quarter) ((quarter - 1) * 3 + 1) : (quarter * 3)


## $.DATRASraw in the DATRAS package uses x[[2]][[name]], written for an older
## structure where x[[2]] was a sub-list of all tables. The current structure is
## a flat named list (CA=[[1]], HH=[[2]], HL=[[3]]), so that method looks for a
## column inside the HH data frame instead of a top-level table. Defining these
## methods on datras_raw (the first class of DATRASextra objects) intercepts $
## dispatch before the broken DATRASraw method is reached.

##' @export
##' @method c datras_raw
c.datras_raw <- function(...) {
  args <- list(...)

  ## rbind.data.frame silently corrupts data when the same column is a factor
  ## in some years and a plain integer/numeric in others: it uses the factor's
  ## level vector as the type and then interprets the other year's integer
  ## values as factor codes. If those codes exceed the number of levels they
  ## become NA. (Example: HH$HydroStNo is a factor with composite-string
  ## levels in early BITS years but a plain integer in later years.)
  ## Fix: convert any column that mixes factor with non-factor types across
  ## years to character in every year, so rbind gets a uniform type.
  for (tbl in c("CA", "HH", "HL")) {
    all_cols <- unique(unlist(lapply(args, function(a) names(a[[tbl]]))))
    if (length(all_cols) == 0L) next
    ## Build a (n_cols x n_args) matrix of first class names in one pass.
    cls_mat <- vapply(args, function(a) {
      vapply(all_cols, function(col) {
        v <- a[[tbl]][[col]]
        if (is.null(v)) NA_character_ else class(v)[1L]
      }, character(1L))
    }, character(length(all_cols)))
    ## Identify columns where factor mixes with non-factor types.
    is_factor <- cls_mat == "factor"
    has_factor <- rowSums(is_factor, na.rm = TRUE) > 0L
    all_factor <- rowSums(!is_factor & !is.na(cls_mat)) == 0L
    mixed_cols <- all_cols[has_factor & !all_factor]
    for (col in mixed_cols) {
      for (i in seq_along(args)) {
        v <- args[[i]][[tbl]][[col]]
        if (!is.null(v)) args[[i]][[tbl]][[col]] <- as.character(v)
      }
    }
  }

  ## Weights of all inputs in one unit: that of the first input with one,
  ## or kg. DATRAS::c.DATRASraw drops the attribute, so it is set again below.
  has_w <- vapply(args, function(a)
    any(.weight_cols %in% names(a[["HH"]])), logical(1))
  w_unit <- NULL
  if (any(has_w)) {
    units <- unlist(lapply(args[has_w], attr, which = "weight_unit"))
    w_unit <- if (length(units) > 0) units[1] else "kg"
    if (length(unique(units)) > 1L || length(units) < sum(has_w)) {
      message("Converting the weights of all inputs to '", w_unit, "'.")
    }
    args[has_w] <- lapply(args[has_w], .convert_weight_unit, to = w_unit,
                          verbose = FALSE)
  }

  ## DATRAS::c.DATRASraw rebuilds the object and keeps only the tables, so the
  ## extraction records of the inputs have to be merged back in explicitly.
  rec <- .extraction_merge(...)

  ans <- do.call(getFromNamespace("c.DATRASraw", "DATRAS"), args)
  ans <- .add_class_datras(ans)
  if (nrow(rec) > 0) attr(ans, "extraction") <- rec

  if (!is.null(w_unit)) attr(ans, "weight_unit") <- w_unit

  ## Keep the unit of swept area if all inputs agree
  units <- lapply(args, attr, which = "swept_area_unit")
  is_null <- vapply(units, is.null, logical(1))
  if (!all(is_null)) {
    u <- unique(unlist(units))
    if (length(u) == 1L && !any(is_null)) {
      attr(ans, "swept_area_unit") <- u
    } else {
      warning("The inputs differ in attribute 'swept_area_unit' (",
              paste(vapply(units, function(z) if (is.null(z)) "none" else z,
                           character(1)), collapse = ", "),
              "); it is dropped.", call. = FALSE)
    }
  }
  ans
}


## DATRAS's [.DATRASraw rebuilds the object when hauls are repeated (e.g.
## x[c(1, 1, 2:n)] for bootstrap resampling) and keeps neither the names of
## the tables, the classes nor any attribute, so that "cm.breaks",
## "weight_unit" (weights in kg would then be taken to be in g) and
## "extraction" were lost. Restore them.
##' @export
"[.datras_raw" <- function(x, i) {
  ans <- NextMethod()
  ## length() of these objects is the number of hauls; compare the tables
  if (!is.list(ans) || is.data.frame(ans) ||
      length(unclass(ans)) != length(unclass(x))) {
    return(ans)
  }
  if (is.null(names(ans))) names(ans) <- names(x)
  for (a in setdiff(names(attributes(x)), c("names", "class"))) {
    if (is.null(attr(ans, a))) attr(ans, a) <- attr(x, a)
  }
  .add_class_datras(ans)
}

##' @export
"$.datras_raw" <- function(x, name) {
  if (name %in% names(x)) .subset2(x, name)
  else .subset2(x, "HH")[[name]]
}

##' @export
"$<-.datras_raw" <- function(x, name, value) {
  if (name %in% names(x)) x[[name]] <- value
  else x[["HH"]][[name]] <- value
  x
}


## Parse midpoints from interval column names such as "[3,4)" produced by cut()
.parse_interval_mids <- function(cn) {
  m <- regmatches(cn, regexpr("[0-9.eE+-]+,[0-9.eE+-]+", cn))
  parts <- strsplit(m, ",")
  vapply(parts, function(p) (as.numeric(p[1L]) + as.numeric(p[2L])) / 2, numeric(1L))
}
