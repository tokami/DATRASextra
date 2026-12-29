quiet <- function(expr) suppressMessages(suppressWarnings(expr))
fg_raw <- subset(mini, Survey == "NS-IBTS" & Year == 2016)
fg_wgt <- quiet(add_total_weight_by_haul_fishglob(
  add_swept_area_fishglob(clean_fishglob(fg_raw))))

test_that("clean_fishglob removes BITS hauls with a missing BySpecRecCode", {
  x <- subset(mini, Survey == "BITS" & Year == 2016 & HaulVal == "V")
  ids <- as.character(x[["HH"]]$haul.id[1:10])
  x[["HH"]]$BySpecRecCode[1:10] <- NA
  out <- quiet(clean_fishglob(x))
  expect_gt(nrow(out[["HH"]]), 0)
  expect_false(anyNA(out[["HH"]]$haul.id))
  expect_false(any(ids %in% as.character(out[["HH"]]$haul.id)))
  expect_true(all(out[["HL"]]$haul.id %in% out[["HH"]]$haul.id))
})

test_that("clean_fishglob keeps NS-IBTS hauls with a missing BySpecRecCode", {
  x <- subset(fg_raw, HaulVal == "V")
  n <- nrow(quiet(clean_fishglob(x))[["HH"]])
  i <- which(x[["HH"]]$BySpecRecCode == 1)[1:5]
  x[["HH"]]$BySpecRecCode[i] <- NA
  out <- quiet(clean_fishglob(x))
  expect_equal(nrow(out[["HH"]]), n)
  expect_false(anyNA(out[["HH"]]$haul.id))
})

test_that("as_fishglob keeps taxa without a genus", {
  ref <- quiet(as_fishglob(fg_wgt))
  sp <- as.character(fg_wgt[["HL"]]$Species[1])
  x <- fg_wgt
  x[["HL"]]$genus[x[["HL"]]$Species == sp] <- NA
  out <- quiet(as_fishglob(x))
  sel <- ref$accepted_name == sp
  expect_true(any(sel))
  expect_equal(nrow(out), nrow(ref))
  expect_equal(sum(out$wgt[out$accepted_name == sp]), sum(ref$wgt[sel]))
  expect_true(all(is.na(out$genus[out$accepted_name == sp])))
})

test_that("as_fishglob sums numbers and weights by haul and species", {
  out <- quiet(as_fishglob(fg_wgt))
  hl <- fg_wgt[["HL"]]
  expect_equal(sum(out$num), sum(hl$Count, na.rm = TRUE))
  expect_equal(sum(out$wgt), sum(hl$Wgt_total, na.rm = TRUE))
  expect_false(any(duplicated(out[c("haul_id", "aphia_id")])))
})

test_that("FishGlob weights work after add_species_info", {
  x <- quiet(add_species_info(clean_fishglob(fg_raw)))
  out <- quiet(add_total_weight_by_haul_fishglob(x))
  expect_equal(sum(out[["HL"]]$Wgt_total, na.rm = TRUE),
               sum(fg_wgt[["HL"]]$Wgt_total, na.rm = TRUE))
})
