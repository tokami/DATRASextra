test_that("the swept area of double beam trawls is doubled", {
  x <- subset(mini, Gear %in% c("BT8", "GOV"))
  bt8 <- which(x[["HH"]]$Gear == "BT8")
  db <- bt8[seq(1, length(bt8), by = 2)]
  expect_gt(length(db), 0)

  ## "DB" on a gear that is not a beam trawl has no effect
  gov <- which(x[["HH"]]$Gear == "GOV")[1:5]

  x[["HH"]]$GearEx <- NA_character_
  x[["HH"]]$GearEx[bt8] <- "SB"
  single <- add_swept_area(x, verbose = FALSE)[["HH"]]

  x[["HH"]]$GearEx[c(db, gov)] <- "DB"
  double <- add_swept_area(x, verbose = FALSE)[["HH"]]

  n_beams <- rep(1, nrow(single))
  n_beams[db] <- 2
  expect_true(any(is.finite(single$SweptArea[db])))
  expect_equal(double$SweptArea, single$SweptArea * n_beams)
  expect_equal(double$SweptArea_median, single$SweptArea_median * n_beams)
  expect_equal(double$WingSpread, single$WingSpread)
})

test_that("add_swept_area works without a GearEx column", {
  x <- subset(mini, Gear %in% c("BT8", "GOV"))
  ref <- add_swept_area(x, verbose = FALSE)[["HH"]]
  x[["HH"]]$GearEx <- NULL
  out <- add_swept_area(x, verbose = FALSE)[["HH"]]
  expect_equal(out$SweptArea, ref$SweptArea)
})

test_that("the fishglob method doubles double beam trawls with a wing spread", {
  x <- subset(mini, Gear %in% c("BT8", "GOV") & Survey %in% c("BTS", "NS-IBTS"))
  bt8 <- x[["HH"]]$Gear == "BT8"
  x[["HH"]]$WingSpread[bt8] <- 8
  ids <- as.character(x[["HH"]]$haul.id[bt8])
  run <- function(x) {
    hh <- suppressWarnings(add_swept_area(x, method = "fishglob"))[["HH"]]
    hh[order(as.character(hh$haul.id)), ]
  }
  x[["HH"]]$GearEx <- ifelse(bt8, "SB", NA)
  single <- run(x)
  x[["HH"]]$GearEx <- ifelse(bt8, "DB", NA)
  double <- run(x)
  n_beams <- ifelse(as.character(single$haul.id) %in% ids, 2, 1)
  expect_true(any(is.finite(single$SweptArea[n_beams == 2])))
  expect_equal(double$SweptArea, single$SweptArea * n_beams)
})

test_that("distances are imputed for gears without any ground speed", {
  x <- subset(mini, Gear == "BT8")
  hh <- x[["HH"]]
  expect_true(all(is.na(hh$GroundSpeed)))
  miss <- is.na(hh$Distance)
  expect_true(any(miss))

  out <- add_swept_area(x, verbose = FALSE)[["HH"]]
  speed <- median(hh$Distance / (hh$HaulDur / 60 * 1852), na.rm = TRUE)
  expect_equal(out$Distance[miss], hh$HaulDur[miss] / 60 * 1852 * speed)
  expect_equal(out$Distance[!miss], hh$Distance[!miss])
  expect_true(all(out$SweptArea_imputed[miss]))
  expect_true(all(is.na(out$GroundSpeed)))

  ## nothing to derive a speed from: missing, but no error
  x[["HH"]]$Distance <- NA_real_
  out <- add_swept_area(x, verbose = FALSE)[["HH"]]
  expect_true(all(is.na(out$SweptArea)))
})

test_that("indices per swept area are per km^2", {
  x <- suppressWarnings(add_total_numbers_by_haul(add_swept_area(dab, verbose = FALSE)))
  x[["HH"]]$all <- "a"
  hh <- x[["HH"]]
  cpue <- as.numeric(hh$HaulN) / hh$SweptArea
  res <- calc_stratified_index(x, strata_var = "all", by = NULL)
  expect_equal(res$index, mean(cpue[is.finite(cpue)]))
})

test_that("hauls without oxygen get an assumed tow duration", {
  x <- subset(mini, Survey == "BITS")
  hh <- x[["HH"]]
  no_oxy <- hh$HaulVal %in% "N"
  expect_true(any(hh$HaulDur[no_oxy] == 0))

  expect_no_warning(out <- add_swept_area(x, verbose = FALSE)[["HH"]])
  expect_equal(out$Distance[no_oxy],
               7.5 / 60 * 1852 * out$GroundSpeed[no_oxy])
  expect_true(all(out$SweptArea[no_oxy] > 0))
  expect_true(all(out$SweptArea_imputed[no_oxy]))
  expect_equal(out$HaulDur, hh$HaulDur)

  expect_warning(old <- add_swept_area(x, verbose = FALSE, no_oxygen_dur = NULL),
                 "swept area of 0")
  expect_equal(out$SweptArea[!no_oxy], old[["HH"]]$SweptArea[!no_oxy])

  expect_error(add_swept_area(x, verbose = FALSE, no_oxygen_dur = 0),
               "positive number")
})

test_that("hauls without oxygen are kept in the index", {
  x <- subset(mini, Survey == "BITS")
  x <- suppressWarnings(add_total_numbers_by_haul(add_swept_area(x, verbose = FALSE)))
  res <- suppressWarnings(calc_stratified_index(x, by = NULL))
  expect_equal(res$n_hauls, sum(is.finite(x[["HH"]]$SweptArea) &
                                  is.finite(as.numeric(x[["HH"]]$HaulN))))
})

test_that("impute_missing is deprecated", {
  x <- subset(mini, Gear == "BT8")
  expect_warning(add_swept_area(x, impute_missing = TRUE, verbose = FALSE),
                 "deprecated")
})

test_that("the fishglob method handles missing models and ground speeds", {
  expect_error(add_swept_area(subset(mini, Survey == "BTS"), method = "fishglob"),
               "no spread models.*simple")

  x <- subset(mini, Survey == "NS-IBTS")
  x[["HH"]]$GroundSpeed <- NA_real_
  miss <- as.character(x[["HH"]]$haul.id[is.na(x[["HH"]]$Distance)])
  expect_gt(length(miss), 0)
  out <- add_swept_area(x, method = "fishglob")[["HH"]]
  is_miss <- as.character(out$haul.id) %in% miss
  expect_true(all(is.na(out$SweptArea[is_miss])))
  expect_true(any(is.finite(out$SweptArea[!is_miss])))
})
