## require(DATRASextra); require(testthat)


## Three rings of points around the origin: a survey area with a hole of about
## 15 units across once max_dist = 1.5 is applied
ring_points <- function() {
  a <- seq(0, 2 * pi, length.out = 80)
  r <- rep(c(9, 10, 11), each = length(a))
  list(x = r * cos(rep(a, 3)), y = r * sin(rep(a, 3)))
}


## make_survey_grid -------------------------------------------------------------

test_that("make_survey_grid without fill_gaps keeps the nearest-neighbour filter", {
  skip_if_not_installed("RANN")

  trawls <- unique(dab[["HH"]][, c("lon", "lat")])
  g <- make_survey_grid(trawls$lon, trawls$lat, 0.1, max_dist = 0.3)

  ## Recorded before fill_gaps was added
  expect_equal(nrow(g), 8326)
  expect_equal(sum(g$X), 22571.8, tolerance = 1e-8)
  expect_equal(sum(g$Y), 471676.5, tolerance = 1e-8)

  obs <- unique(stats::na.omit(cbind(trawls$lon, trawls$lat)))
  d <- RANN::nn2(obs, as.matrix(g[, c("X", "Y")]), k = 1)$nn.dists[, 1]
  expect_true(all(d <= 0.3))
})

test_that("fill_gaps closes holes narrower than about 2 * fill_gaps", {
  skip_if_not_installed("RANN")

  p <- ring_points()
  centre <- function(g) any(abs(g$X) < 0.3 & abs(g$Y) < 0.3)

  g0 <- make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5)
  g_small <- make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5, fill_gaps = 5)
  g_large <- make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5, fill_gaps = 10)

  expect_false(centre(g0))
  expect_false(centre(g_small))
  expect_true(centre(g_large))

  ## Filling only adds nodes, and the outer edge grows by at most one cell
  key <- function(g) paste(g$X, g$Y)
  expect_true(all(key(g0) %in% key(g_large)))
  radius <- function(g) max(sqrt(g$X^2 + g$Y^2))
  expect_lte(radius(g_large), radius(g0) + 0.5)
})

test_that("fill_gaps needs max_dist and keeps the time dimension", {
  skip_if_not_installed("RANN")

  p <- ring_points()
  expect_error(make_survey_grid(p$x, p$y, 0.5, fill_gaps = 5), "max_dist")

  g <- make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5, fill_gaps = 10,
                        time = 2001:2003)
  expect_equal(sort(unique(g$year)), 2001:2003)
  expect_equal(nrow(g), 3 * nrow(make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5,
                                                  fill_gaps = 10)))
})


## add_grid_support -------------------------------------------------------------

test_that("add_grid_support flags support by year and window", {
  skip_if_not_installed("RANN")

  ## Hauls in the west in 2001, in the east in 2003, everywhere in 2005
  west <- expand.grid(x = 0:4, y = 0:4)
  east <- expand.grid(x = 10:14, y = 0:4)
  hx <- c(west$x, east$x, west$x, east$x)
  hy <- c(west$y, east$y, west$y, east$y)
  ht <- rep(c(2001, 2003, 2005, 2005), each = nrow(west))

  grid <- make_survey_grid(hx, hy, 1, max_dist = 1, time = 2001:2005)
  out <- add_grid_support(grid, hx, hy, ht, max_dist = 1, window = 1)

  is_west <- out$X <= 5
  ## 2002: 2001 (west) and 2003 (east) are within one year
  expect_true(all(out$supported[out$year == 2002]))
  ## 2001: only the west is supported
  expect_true(all(out$supported[out$year == 2001 & is_west]))
  expect_false(any(out$supported[out$year == 2001 & !is_west]))

  ## window = 0: 2002 and 2004 have no hauls
  out0 <- add_grid_support(grid, hx, hy, ht, max_dist = 1, window = 0)
  expect_false(any(out0$supported[out0$year %in% c(2002, 2004)]))

  ## coverage over the 5 grid years: west covered in 2001 and 2005
  expect_true(all(out$coverage >= 0 & out$coverage <= 1))
  expect_equal(unique(out$coverage[is_west]), 2 / 5)
  expect_equal(unique(out$coverage[!is_west]), 2 / 5)
  expect_equal(nrow(out), nrow(grid))
})

test_that("add_grid_support without a year column uses all hauls", {
  skip_if_not_installed("RANN")

  p <- ring_points()
  grid <- make_survey_grid(p$x, p$y, 0.5, max_dist = 1.5)
  out <- add_grid_support(grid, p$x, p$y, rep(2001, length(p$x)), max_dist = 1.5)
  expect_true(all(out$supported))
  expect_true(all(out$coverage == 1))
})

test_that("add_grid_support by group, with depth range and minimum coverage", {
  skip_if_not_installed("RANN")

  grid <- expand.grid(X = 0:10, Y = 0)
  grid$Depth <- grid$X * 10
  ## quarter 1 hauls at x = 2 (3 years) and x = 6 (1 year); quarter 3 at x = 8
  hx <- c(2, 2, 2, 6, 8, 8)
  hy <- rep(0, 6)
  yr <- c(2001, 2002, 2003, 2001, 2001, 2002)
  q <- c(1, 1, 1, 1, 3, 3)

  out <- add_grid_support(grid, hx, hy, yr, max_dist = 1, by = q)
  expect_equal(names(out), c("X", "Y", "Depth", "supported_1", "coverage_1",
                             "supported_3", "coverage_3"))
  ## quarter 1: three years, the node at x = 6 is covered in one of them
  expect_equal(out$coverage_1, c(0, 1, 1, 1, 0, 1/3, 1/3, 1/3, 0, 0, 0))
  expect_equal(out$coverage_3, c(rep(0, 7), 1, 1, 1, 0))

  ## the same as running each quarter alone
  q1 <- add_grid_support(grid, hx[q == 1], hy[q == 1], yr[q == 1], max_dist = 1)
  expect_equal(out$coverage_1, q1$coverage)
  expect_equal(out$supported_1, q1$supported)

  ## minimum coverage drops the node covered in one of three years
  out2 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, by = q,
                           min_coverage = 0.5)
  expect_equal(which(out2$supported_1) - 1, 1:3)

  ## depth range of the hauls of each quarter (20-60 m and 80 m)
  out3 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, by = q,
                           depth = hx * 10)
  expect_equal(which(out3$in_depth_range_1) - 1, 2:6)
  expect_equal(which(out3$supported_1) - 1, c(2, 3, 5, 6))
  expect_equal(which(out3$supported_3) - 1, 8)

  ## a quarter without haul depths: FALSE with a warning, not NA
  dq <- ifelse(q == 3, NA, hx * 10)
  expect_warning(out5 <- add_grid_support(grid, hx, hy, yr, max_dist = 1,
                                          by = q, depth = dq),
                 "No haul depths \\(by = 3\\)")
  expect_false(anyNA(out5$supported_3))
  expect_false(any(out5$supported_3))
  expect_equal(out5$supported_1, out3$supported_1)

  ## NA in by: hauls not used
  out4 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, by = ifelse(q == 3, NA, q))
  expect_false(any(grepl("_3$", names(out4))))

  ## running again replaces the columns
  expect_equal(add_grid_support(out, hx, hy, yr, max_dist = 1, by = q), out)
})

test_that("add_grid_support with local depth support (depth_tol)", {
  skip_if_not_installed("RANN")

  ## a slope at 100 m next to a trench at 300 m; hauls only in the trench,
  ## except one on the slope at x = 0
  grid <- expand.grid(X = 0:4, Y = 0:1)
  grid$Depth <- ifelse(grid$Y == 0, 100, 300)
  hx <- c(0, 0:4)
  hy <- c(0, rep(1, 5))
  hd <- c(100, rep(300, 5))
  yr <- rep(2001, 6)

  ## the overall depth range (100-300 m) holds all nodes
  out0 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd)
  expect_true(all(out0$supported))
  expect_false("local_depth_ok" %in% names(out0))

  out <- add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd,
                          depth_tol = 0.35)
  slope <- out$Y == 0
  ## slope nodes: only the haul at x = 0 is at a similar depth, within 1 of
  ## the nodes at x = 0 and 1
  expect_equal(out$local_depth_hauls[slope], c(1, 1, 0, 0, 0))
  ## trench nodes: the trench hauls within 1 (2 at the ends, 3 inside)
  expect_equal(out$local_depth_hauls[!slope], c(2, 3, 3, 3, 2))
  expect_equal(out$supported, out$local_depth_ok)
  expect_equal(which(out$supported & slope), 1:2)

  ## min_hauls
  out2 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd,
                           depth_tol = 0.35, min_hauls = 3)
  expect_equal(out2$X[out2$supported], 1:3)

  ## tolerance is relative: 100 m and 300 m are a factor of 3 apart, so with
  ## depth_tol = 2 the trench hauls count for the slope
  out3 <- add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd,
                           depth_tol = 2)
  expect_equal(out3$local_depth_hauls[slope], c(2, 2, 1, 1, 1))

  ## by group adds a suffix; a year column repeats the nodes
  gy <- merge(grid, data.frame(year = 2001:2002), by = NULL)
  out4 <- add_grid_support(gy, hx, hy, yr, max_dist = 1, depth = hd,
                           depth_tol = 0.35, by = rep(1, 6))
  expect_true(all(c("local_depth_hauls_1", "local_depth_ok_1") %in% names(out4)))
  expect_equal(out4$local_depth_hauls_1[out4$year == 2002],
               out$local_depth_hauls)

  ## nodes without depth and hauls without depth do not count
  g5 <- grid
  g5$Depth[1] <- NA
  out5 <- add_grid_support(g5, hx, hy, yr, max_dist = 1,
                           depth = c(NA, hd[-1]), depth_tol = 0.35)
  expect_equal(out5$local_depth_hauls[slope], rep(0, 5))
  expect_false(anyNA(out5$local_depth_ok))

  ## argument checks
  expect_error(add_grid_support(grid, hx, hy, yr, max_dist = 1, depth_tol = 0.3),
               "depth_tol requires depth")
  expect_error(add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd,
                                depth_tol = -1), "depth_tol must be")
  expect_error(add_grid_support(grid, hx, hy, yr, max_dist = 1, depth = hd,
                                depth_tol = 0.3, min_hauls = 0), "min_hauls must be")
})

test_that("add_grid_support checks its inputs", {
  expect_error(add_grid_support(data.frame(X = 1, Y = 1), 1, 1, 1, max_dist = 1,
                                by = 1:2), "by must have")
  expect_error(add_grid_support(data.frame(X = 1, Y = 1), 1, 1, 1, max_dist = 1,
                                depth = 1), "column 'Depth'")
  expect_error(add_grid_support(data.frame(X = 1, Y = 1), 1, 1, 1, max_dist = 1,
                                min_coverage = 2), "between 0 and 1")
  expect_error(add_grid_support(data.frame(a = 1), 1, 1, 1, max_dist = 1), "X and Y")
  expect_error(add_grid_support(data.frame(X = 1, Y = 1), 1:2, 1, 1, max_dist = 1),
               "same length")
})


## add_bathymetry ---------------------------------------------------------------

test_that("add_bathymetry adds positive depth, NA on land and outside", {
  skip_if_not_installed("marmap")

  ## Depth increases eastwards; land west of lon 0.2
  xyz <- expand.grid(lon = seq(0, 2, by = 0.5), lat = seq(50, 52, by = 0.5))
  xyz$z <- -100 * xyz$lon + 20
  bathy <- marmap::as.bathy(xyz)

  d <- data.frame(lon = c(0, 1, 2, 5, NA), lat = c(50, 51, 52, 51, 51))
  out <- add_bathymetry(d, bathy = bathy, depth_range = c(50, 150))

  expect_equal(out$Depth, c(NA, 80, 180, NA, NA))
  expect_equal(out$depth_ok, c(FALSE, TRUE, FALSE, FALSE, FALSE))

  ## datras_raw: added to HH under another name
  x <- dab
  hh <- x[["HH"]]
  hh$lon <- 1
  hh$lat <- 51
  x[["HH"]] <- hh
  y <- add_bathymetry(x, bathy = bathy, col = "DepthNOAA")
  expect_true(all(y[["HH"]]$DepthNOAA == 80))
  expect_equal(y[["HH"]]$Depth, x[["HH"]]$Depth)

  ## clamp: depths outside the range set to its limits, land stays NA
  out2 <- add_bathymetry(d, bathy = bathy, depth_range = c(50, 150), clamp = TRUE)
  expect_equal(out2$Depth, c(NA, 80, 150, NA, NA))
  expect_equal(out2$depth_ok, out$depth_ok)

  expect_error(add_bathymetry(d, bathy = bathy, depth_range = 1), "length 2")
  expect_error(add_bathymetry(d, bathy = bathy, clamp = TRUE), "requires depth_range")
})


## suggest_length_cuts ----------------------------------------------------------

test_that("suggest_length_cuts splits the catch into about equal groups", {
  x <- suppressWarnings(add_numbers_at_length(dab))
  cuts <- suggest_length_cuts(x, 3)

  expect_equal(cuts[1], 0)
  expect_equal(cuts[length(cuts)], Inf)
  expect_length(cuts, 4)
  expect_equal(sum(attr(cuts, "shares")), 1)
  expect_true(all(abs(attr(cuts, "shares") - 1 / 3) < 0.15))
  expect_equal(attr(cuts, "labels")[3], paste0(cuts[3], "+ cm"))

  ## The shares are those of add_total_numbers_by_haul()
  y <- add_total_numbers_by_haul(x, length_cuts = cuts)
  tot <- colSums(y[["HH"]]$HaulN)
  expect_equal(unname(tot / sum(tot)), attr(cuts, "shares"))
})

test_that("suggest_length_cuts warns when fewer groups are possible", {
  x <- suppressWarnings(add_numbers_at_length(dab))
  expect_warning(cuts <- suggest_length_cuts(x, 200), "distinct length groups")
  expect_lt(length(cuts) - 1, 200)
  expect_false(any(attr(cuts, "shares") == 0))

  expect_error(suggest_length_cuts(dab, 3), "add_numbers_at_length")
  expect_error(suggest_length_cuts(x, 1), "at least 2")
})


## add_xy -----------------------------------------------------------------------

test_that("add_xy projects and back-transforms coordinates", {
  skip_if_not_installed("sf")

  x <- add_xy(dab)
  hh <- x[["HH"]]
  expect_true(all(c("X", "Y") %in% names(hh)))
  ## EPSG:3035 in km for the North Sea
  expect_true(all(hh$X > 3000 & hh$X < 5000, na.rm = TRUE))

  back <- add_xy(data.frame(X = hh$X, Y = hh$Y), inverse = TRUE)
  expect_equal(back$lon, hh$lon, tolerance = 1e-8)
  expect_equal(back$lat, hh$lat, tolerance = 1e-8)

  ## Metres, and missing positions
  d <- data.frame(lon = c(hh$lon[1], NA), lat = c(hh$lat[1], 56))
  m <- add_xy(d, units = "m")
  expect_equal(m$X[1], hh$X[1] * 1000, tolerance = 1e-8)
  expect_true(is.na(m$X[2]))

  expect_error(add_xy(data.frame(a = 1)), "lon")
})


## add_grid_occupancy and get_grid_distance ---------------------------------------

test_that("add_grid_occupancy counts the years with positive hauls nearby", {
  skip_if_not_installed("RANN")

  grid <- expand.grid(X = 0:10, Y = 0:2)
  grid$Depth <- grid$X * 10
  ## year 1 at x = 2 and 8; year 2 at x = 2; year 3 at x = 2.5
  x <- c(2, 8, 2, 2.5)
  y <- c(1, 1, 1, 1)
  yr <- c(1, 1, 2, 3)

  g <- add_grid_occupancy(grid, x, y, yr, max_dist = 1)
  n <- g$occupied_years[g$Y == 1]
  expect_equal(n, c(0, 2, 3, 3, 0, 0, 0, 1, 1, 1, 0))
  expect_equal(g$occupied, g$occupied_years >= 1)
  expect_false("in_depth_range" %in% names(g))

  ## at least 2 years: the patch around the single haul at x = 8 goes
  g2 <- add_grid_occupancy(grid, x, y, yr, max_dist = 1, min_years = 2)
  expect_equal(sort(unique(g2$X[g2$occupied])), 1:3)

  ## depth range of the positive hauls (20 to 80 m)
  g3 <- add_grid_occupancy(grid, x, y, yr, max_dist = 1, depth = x * 10)
  expect_equal(sort(unique(g3$X[g3$occupied])), c(2, 3, 7, 8))
  expect_equal(g3$in_depth_range, g3$Depth >= 20 & g3$Depth <= 80)

  ## no haul depths: FALSE with a warning, not NA
  expect_warning(g5 <- add_grid_occupancy(grid, x, y, yr, max_dist = 1,
                                          depth = rep(NA_real_, 4)),
                 "No haul depths")
  expect_false(anyNA(g5$occupied))
  expect_false(any(g5$occupied))
  expect_equal(nrow(g5[g5$occupied, ]), 0)

  ## without time: all hauls count as one year
  g4 <- add_grid_occupancy(grid, x, y, max_dist = 1)
  expect_equal(max(g4$occupied_years), 1)
})


test_that("add_grid_occupancy uses other coordinates and keeps grid years", {
  skip_if_not_installed("RANN")

  hh <- dab[["HH"]]
  pos <- hh[hh$Year %in% c("2020", "2021"), ]
  grid <- make_survey_grid(hh$lon, hh$lat, resolution = 0.5,
                           time = c(2020, 2021))
  names(grid)[1:2] <- c("lon", "lat")

  g <- add_grid_occupancy(grid, pos$lon, pos$lat, pos$Year, max_dist = 0.3,
                          coords = c("lon", "lat"))
  expect_equal(nrow(g), nrow(grid))
  expect_true(all(g$occupied_years %in% 0:2))
  ## the same for both years of a node
  expect_equal(g$occupied_years[g$year == 2020], g$occupied_years[g$year == 2021])
  expect_true(any(g$occupied) && !all(g$occupied))

  expect_error(add_grid_occupancy(grid, 1, 1, max_dist = 1), "columns 'X'")
  expect_error(add_grid_occupancy(g, 1, 1, max_dist = 1, coords = c("lon", "lat"),
                                  depth = 1), "column 'Depth'")
})


test_that("get_grid_distance returns the distance to the nearest node", {
  skip_if_not_installed("RANN")

  grid <- expand.grid(X = 0:2, Y = 0:2)
  d <- get_grid_distance(c(1, 5, 2.5, NA), c(1, 2, 2.5, 0), grid)
  expect_equal(d, c(0, 3, sqrt(0.5), NA))

  grid2 <- data.frame(lon = 0, lat = 0)
  expect_equal(get_grid_distance(3, 4, grid2, coords = c("lon", "lat")), 5)
  expect_error(get_grid_distance(1, 1, grid2), "columns 'X'")
  expect_error(get_grid_distance(1:2, 1, grid), "same length")
})
