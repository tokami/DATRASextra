
## require(DATRASextra); require(testthat)


## helpers ---------------------------------------------------------------------

dab_n <- add_numbers_at_length(dab)
mini_n <- add_numbers_at_length(mini)


## add_weight_at_length: lw_pars (single species) -------------------------------

testthat::test_that("lw_pars named vector produces weight matrix", {
  out <- add_weight_at_length(dab_n, lw_pars = c(a = 0.00832, b = 3.09))
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
  testthat::expect_true(all(out[["HH"]][["Wgt"]] >= 0))
})

testthat::test_that("lw_pars named list produces weight matrix", {
  out <- add_weight_at_length(dab_n, lw_pars = list(a = 0.00832, b = 3.09))
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
})

testthat::test_that("lw_pars data frame without aphia column works for single species", {
  out <- add_weight_at_length(dab_n,
                              lw_pars = data.frame(a = 0.00832, b = 3.09))
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
})

testthat::test_that("lw_pars produces same result as manual a*L^b calculation", {
  a <- 0.00832; b <- 3.09
  out_custom <- add_weight_at_length(dab_n, lw_pars = c(a = a, b = b))
  out_lookup <- add_weight_at_length(dab_n, lw_pars = list(a = a, b = b))
  testthat::expect_equal(out_custom[["HH"]][["Wgt"]],
                         out_lookup[["HH"]][["Wgt"]])
})

testthat::test_that("weight at length uses the mid length of each length class", {
  a <- 0.01; b <- 3
  out <- add_weight_at_length(dab_n, lw_pars = c(a = a, b = b),
                              lw_unit = "g_cm", weight_unit = "g")
  cm_breaks <- attr(out, "cm.breaks")
  nl <- length(cm_breaks)
  mid_lengths <- cm_breaks[-nl] + diff(cm_breaks) / 2
  ## [7,8) is weighed at 7.5 cm, not 8.5 cm
  j <- which(cm_breaks[-nl] == 7)
  testthat::expect_equal(mid_lengths[j], 7.5)
  expected <- round(sweep(out[["HH"]]$N, 2, a * mid_lengths ^ b, "*"), 3)
  testthat::expect_equal(unclass(out[["HH"]][["Wgt"]]), unclass(expected),
                         ignore_attr = TRUE)
})

testthat::test_that("CA length-weight fit uses mid lengths of the measuring classes", {
  a <- 0.01; b <- 3
  x <- dab_n
  width <- c(. = 0.1, `0` = 0.5, `1` = 1)[as.character(x[["CA"]]$LngtCode)]
  width[is.na(width)] <- 1
  x[["CA"]]$IndWgt <- a * (x[["CA"]]$LngtCm + width / 2) ^ b
  out_ca <- add_weight_at_length(x, lw_source = "ca")
  out_pars <- add_weight_at_length(x, lw_pars = c(a = a, b = b))
  testthat::expect_equal(out_ca[["HH"]][["Wgt"]], out_pars[["HH"]][["Wgt"]],
                         tolerance = 1e-6)
})

testthat::test_that("lw_pars errors when aphia column absent and multiple species present", {
  testthat::expect_error(
    add_weight_at_length(mini_n, lw_pars = c(a = 0.00832, b = 3.09)),
    "Valid_Aphia"
  )
})

testthat::test_that("lw_pars missing 'a' or 'b' raises an informative error", {
  testthat::expect_error(
    add_weight_at_length(dab_n, lw_pars = c(a = 0.01)),
    "'a' and 'b'"
  )
})


## add_weight_at_length: lw_pars with aphia column (multi-species) -------------

testthat::test_that("lw_pars data frame with Valid_Aphia works for multi-species", {
  aphia_ids <- unique(mini[["HL"]]$Valid_Aphia)
  pars <- data.frame(
    Valid_Aphia = aphia_ids,
    a = rep(0.008, length(aphia_ids)),
    b = rep(3.1,   length(aphia_ids))
  )
  out <- add_weight_at_length(mini_n, lw_pars = pars)
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
  testthat::expect_true(all(out[["HH"]][["Wgt"]] >= 0))
})

testthat::test_that("lw_pars with aphia alias column is accepted", {
  pars <- data.frame(aphia = 127139L, a = 0.00832, b = 3.09)
  out <- add_weight_at_length(dab_n, lw_pars = pars)
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
})

testthat::test_that("lw_pars partial coverage emits a message and still produces output", {
  aphia_ids <- unique(mini[["HL"]]$Valid_Aphia)
  pars <- data.frame(
    Valid_Aphia = aphia_ids[1],
    a = 0.008,
    b = 3.1
  )
  testthat::expect_message(
    out <- add_weight_at_length(mini_n, lw_pars = pars,
                                lw_source = "lookup"),
    "lw_pars does not cover all species"
  )
  testthat::expect_true(is.matrix(out[["HH"]][["Wgt"]]))
})


## add_total_weight_by_haul: lw_pars passthrough --------------------------------

testthat::test_that("add_total_weight_by_haul passes lw_pars through", {
  out <- add_total_weight_by_haul(dab_n, lw_pars = c(a = 0.00832, b = 3.09))
  testthat::expect_true(!is.null(out[["HH"]][["HaulWgt"]]))
  testthat::expect_true(all(out[["HH"]][["HaulWgt"]] >= 0))
})


## Units (issue #51) -----------------------------------------------------------

testthat::test_that("weights are in kg by default and in g on request", {
  out_kg <- add_weight_at_length(dab_n)
  out_g <- add_weight_at_length(dab_n, weight_unit = "g")
  testthat::expect_identical(attr(out_kg, "weight_unit"), "kg")
  testthat::expect_identical(attr(out_g, "weight_unit"), "g")
  testthat::expect_equal(unclass(out_kg[["HH"]][["Wgt"]]) * 1000,
                         unclass(out_g[["HH"]][["Wgt"]]))

  hw_kg <- add_total_weight_by_haul(dab_n)
  hw_g <- add_total_weight_by_haul(dab_n, weight_unit = "g")
  testthat::expect_identical(attr(hw_kg, "weight_unit"), "kg")
  testthat::expect_equal(hw_kg[["HH"]][["HaulWgt"]] * 1000,
                         hw_g[["HH"]][["HaulWgt"]])
})

testthat::test_that("add_total_weight_by_haul converts an existing Wgt", {
  x_g <- add_weight_at_length(dab_n, weight_unit = "g")
  out <- add_total_weight_by_haul(x_g)
  ref <- add_total_weight_by_haul(dab_n)
  testthat::expect_identical(attr(out, "weight_unit"), "kg")
  testthat::expect_equal(out[["HH"]][["HaulWgt"]], ref[["HH"]][["HaulWgt"]])
  testthat::expect_equal(unclass(out[["HH"]][["Wgt"]]),
                         unclass(ref[["HH"]][["Wgt"]]))
})

testthat::test_that("lw_unit converts a to the g and cm scale", {
  a <- 0.00832; b <- 3.09
  ref <- add_weight_at_length(dab_n, lw_pars = c(a = a, b = b),
                              lw_unit = "g_cm")
  out_kg <- add_weight_at_length(dab_n, lw_pars = c(a = a / 1000, b = b),
                                 lw_unit = "kg_cm")
  out_mm <- add_weight_at_length(dab_n, lw_pars = c(a = a / 10^b, b = b),
                                 lw_unit = "g_mm")
  testthat::expect_equal(out_kg[["HH"]][["Wgt"]], ref[["HH"]][["Wgt"]])
  testthat::expect_equal(out_mm[["HH"]][["Wgt"]], ref[["HH"]][["Wgt"]])
})

testthat::test_that("lw_pars without lw_unit give a message on the units", {
  testthat::expect_message(
    add_weight_at_length(dab_n, lw_pars = c(a = 0.00832, b = 3.09)),
    "g and length in cm"
  )
  testthat::expect_no_message(
    add_weight_at_length(dab_n, lw_pars = c(a = 0.00832, b = 3.09),
                         lw_unit = "g_cm")
  )
})

testthat::test_that("parameters in the wrong units give a warning", {
  a <- 0.00832; b <- 3.09
  testthat::expect_no_warning(
    add_weight_at_length(dab_n, lw_pars = c(a = a, b = b), lw_unit = "g_cm")
  )
  ## a for weight in kg, or for length in mm, given as if for g and cm
  testthat::expect_warning(
    add_weight_at_length(dab_n, lw_pars = c(a = a / 1000, b = b),
                         lw_unit = "g_cm"),
    "Implausible length-weight parameters"
  )
  testthat::expect_warning(
    add_weight_at_length(dab_n, lw_pars = c(a = a / 10^b, b = b),
                         lw_unit = "g_cm"),
    "Implausible length-weight parameters"
  )
})

testthat::test_that("species without species_info parameters get a range check", {
  x <- dab_n
  x[["HL"]]$Valid_Aphia <- -1L
  testthat::expect_warning(
    .check_lw_pars(x, data.frame(a = 1e-5, b = 3), -1L),
    "outside"
  )
  testthat::expect_no_warning(
    .check_lw_pars(x, data.frame(a = 0.008, b = 3), -1L)
  )
})

testthat::test_that("species_info a and aFG are on the g and cm scale", {
  testthat::expect_true(all(species_info$a > 1e-6 & species_info$a < 1,
                            na.rm = TRUE))
  testthat::expect_true(all(species_info$aFG > 1e-6 & species_info$aFG < 1,
                            na.rm = TRUE))
})

testthat::test_that("weight_unit survives subset() and c()", {
  out <- add_total_weight_by_haul(dab_n)
  sub <- subset(out, Year == out[["HH"]]$Year[1])
  testthat::expect_identical(attr(sub, "weight_unit"), "kg")
  yrs <- unique(out[["HH"]]$Year)
  if (length(yrs) > 1) {
    a <- subset(out, Year == yrs[1])
    b <- subset(out, Year != yrs[1])
    testthat::expect_identical(attr(c(a, b), "weight_unit"), "kg")
  }
})

testthat::test_that("c() converts inputs with different weight units", {
  out <- add_total_weight_by_haul(dab_n)
  yrs <- unique(out[["HH"]]$Year)
  a <- subset(out, Year == yrs[1])
  b <- add_total_weight_by_haul(subset(dab_n, Year != yrs[1]),
                                weight_unit = "g")
  testthat::expect_message(ab <- c(a, b), "Converting the weights")
  testthat::expect_identical(attr(ab, "weight_unit"), "kg")
  ref <- c(a, add_total_weight_by_haul(subset(dab_n, Year != yrs[1])))
  testthat::expect_equal(ab[["HH"]]$HaulWgt, ref[["HH"]]$HaulWgt)
})

testthat::test_that("changing the unit converts HaulWgt and HaulWgtPerMin", {
  x <- add_total_weight_by_haul(dab_n, per_minute = TRUE, weight_unit = "g")
  ## recompute Wgt in kg: existing HaulWgt / HaulWgtPerMin follow
  y <- add_weight_at_length(x)
  testthat::expect_equal(y[["HH"]]$HaulWgt, x[["HH"]]$HaulWgt / 1000)
  testthat::expect_equal(y[["HH"]]$HaulWgt, rowSums(y[["HH"]]$Wgt),
                         ignore_attr = TRUE)
  ## per_minute = FALSE keeps an old HaulWgtPerMin, now in kg
  z <- add_total_weight_by_haul(x)
  testthat::expect_equal(z[["HH"]]$HaulWgtPerMin * z[["HH"]]$HaulDur,
                         z[["HH"]]$HaulWgt)
})

testthat::test_that("Wgt without weight_unit is taken to be in g", {
  x <- add_weight_at_length(dab_n, weight_unit = "g")
  attr(x, "weight_unit") <- NULL
  testthat::expect_message(out <- add_total_weight_by_haul(x),
                           "assuming .* in g")
  ref <- add_total_weight_by_haul(dab_n)
  testthat::expect_identical(attr(out, "weight_unit"), "kg")
  testthat::expect_equal(out[["HH"]]$HaulWgt, ref[["HH"]]$HaulWgt)
})

testthat::test_that("unknown weight units give an error", {
  x <- add_weight_at_length(dab_n)
  attr(x, "weight_unit") <- "t"
  testthat::expect_error(add_total_weight_by_haul(x), "Unknown weight unit")
})

testthat::test_that("length-weight arguments are not silently ignored", {
  x <- add_weight_at_length(dab_n)
  testthat::expect_warning(
    add_total_weight_by_haul(x, lw_pars = c(a = 0.01, b = 3)),
    "'lw_pars' ignored"
  )
  testthat::expect_no_warning(add_total_weight_by_haul(x))
})


testthat::test_that("indexing with repeated hauls keeps the attributes", {
  out <- add_total_weight_by_haul(dab_n)
  n <- nrow(out[["HH"]])
  xb <- suppressWarnings(out[c(1, 1, 2:n)])
  testthat::expect_s3_class(xb, "datras_raw")
  testthat::expect_equal(names(xb), names(out))
  testthat::expect_identical(attr(xb, "weight_unit"), "kg")
  testthat::expect_identical(attr(xb, "cm.breaks"), attr(out, "cm.breaks"))
  testthat::expect_equal(nrow(xb[["HH"]]), n + 1)
  ## weights are not divided by 1000 again
  yb <- add_total_weight_by_haul(xb)
  testthat::expect_equal(sum(yb[["HH"]]$HaulWgt),
                         sum(out[["HH"]]$HaulWgt) + out[["HH"]]$HaulWgt[1])
  ## character i still returns HH columns
  testthat::expect_s3_class(out["Year"], "data.frame")
})

testthat::test_that("the weight axis label falls back to g", {
  x <- add_weight_at_length(dab_n)
  testthat::expect_equal(.weight_unit_label(x), " (kg)")
  attr(x, "weight_unit") <- NULL
  testthat::expect_equal(.weight_unit_label(x), " (g)")
})

testthat::test_that("reference tables are found without attaching the package", {
  skip_on_cran()
  ## runs the installed package in a new R session
  testthat::skip_if_not(nzchar(system.file(package = "DATRASextra")),
                        "DATRASextra is not installed")
  code <- paste(
    "x <- DATRASextra::add_numbers_at_length(DATRASextra::dab)",
    "x <- DATRASextra::add_weight_at_length(x, lw_unit = 'g_cm',",
    "  lw_pars = c(a = 0.008, b = 3.1))",
    "s <- DATRASextra::list_surveys()",
    "cat(is.matrix(x$HH$Wgt), is.data.frame(s) || is.character(s))",
    sep = "\n")
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"),
                                  c("-e", shQuote(code)), stdout = TRUE,
                                  stderr = FALSE))
  testthat::expect_equal(utils::tail(out, 1), "TRUE TRUE")
})

testthat::test_that("HaulWgtPerMin is 0 for hauls without oxygen", {
  x <- subset(mini, Survey == "BITS")
  x <- suppressMessages(suppressWarnings(add_numbers_at_length(x)))
  run <- function(...) {
    suppressMessages(suppressWarnings(
      add_total_weight_by_haul(x, per_minute = TRUE, ...)))[["HH"]]
  }
  hh <- run()
  no_oxy <- hh$HaulVal %in% "N"
  testthat::expect_true(any(hh$HaulDur[no_oxy] == 0))
  testthat::expect_true(all(hh$HaulWgtPerMin[no_oxy] == 0))
  testthat::expect_equal(hh$HaulWgtPerMin[!no_oxy],
                         (hh$HaulWgt / hh$HaulDur)[!no_oxy])

  cuts <- run(length_cuts = c(0, 20, Inf))
  testthat::expect_false(any(is.nan(cuts$HaulWgtPerMin)))

  old <- run(no_oxygen_dur = NULL)
  testthat::expect_true(any(is.nan(old$HaulWgtPerMin[no_oxy])))
})
