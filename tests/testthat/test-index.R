quiet <- function(expr) suppressMessages(suppressWarnings(expr))

test_that("single-haul strata get the pooled variance, with Satterthwaite df", {
  cpue <- c(1, 3, 5, 10, 14, 20)
  strata <- c("a", "a", "a", "b", "b", "c")
  areas <- c(a = 1, b = 2, c = 1)
  res <- .stratified_index_one(cpue, strata, areas, 0.95)

  expect_equal(res$index, (1 * 3 + 2 * 12 + 1 * 20) / 4)
  expect_equal(res$n_strata_single_haul, 1)
  ## s2: a = 4 (df 2), b = 8 (df 1), pooled = 16 / 3
  v <- (1 * 4 / 3 + 4 * 8 / 2 + 1 * (16 / 3) / 1) / 16
  expect_equal(res$se, sqrt(v))
  part_a <- (1 / 3 + 2 / 3) * 4 / 16
  part_b <- (4 / 2 + 1 / 3) * 8 / 16
  df <- v^2 / (part_a^2 / 2 + part_b^2 / 1)
  expect_equal(res$ci_upper, res$index + qt(0.975, df) * sqrt(v))
})

test_that("a single stratum gives the usual t interval", {
  y <- c(2, 4, 9, 7)
  res <- .stratified_index_one(y, rep("a", 4), c(a = 1), 0.95)
  expect_equal(c(res$ci_lower, res$ci_upper), as.vector(t.test(y)$conf.int))
})

test_that("variance edge cases", {
  res <- .stratified_index_one(c(1, 2), c("a", "b"), c(a = 1, b = 1), 0.95)
  expect_equal(res$index, 1.5)
  expect_true(is.na(res$se))
  res <- .stratified_index_one(c(0, 0, 0), c("a", "a", "b"), c(a = 1, b = 1), 0.95)
  expect_equal(c(res$se, res$ci_lower, res$ci_upper), c(0, 0, 0))
})

test_that("common_strata uses the strata sampled in every year", {
  x <- subset(mini, Survey == "NS-IBTS" & Quarter %in% c(1, 3) & Year %in% 2016:2018)
  x <- quiet(add_total_numbers_by_haul(add_swept_area(x, verbose = FALSE)))
  by <- c("Quarter", "Year")
  w <- capture_warnings(calc_stratified_index(x, by = by))
  expect_true(any(grepl("sampled in every year", w)))
  res <- quiet(calc_stratified_index(x, by = by, common_strata = TRUE))
  hh <- x[["HH"]]
  hh <- hh[is.finite(as.numeric(hh$HaulN) / hh$SweptArea) & !is.na(hh$StatRec), ]
  for (q in c(1, 3)) {
    h <- hh[hh$Quarter == q, ]
    sampled <- lapply(split(as.character(h$StatRec), as.character(h$Year)), unique)
    expect_equal(unique(res$n_strata[res$Quarter == q]),
                 length(Reduce(intersect, sampled)))
  }
  expect_error(calc_stratified_index(x, by = "Quarter", common_strata = TRUE),
               "requires")
})

test_that("common_strata without any common stratum warns", {
  x <- subset(mini, Survey == "EVHOE")
  x <- quiet(add_total_numbers_by_haul(add_swept_area(x, verbose = FALSE)))
  expect_warning(res <- calc_stratified_index(x, common_strata = TRUE),
                 "No stratum was sampled in every year")
  expect_equal(nrow(res), 0)
})

test_that("per_hour keeps hauls without oxygen", {
  x <- quiet(add_total_numbers_by_haul(subset(mini, Survey == "BITS")))
  hh <- x[["HH"]]
  n_zero <- sum(hh$HaulVal %in% "N" & hh$HaulDur == 0)
  expect_gt(n_zero, 0)
  run <- function(...) quiet(calc_stratified_index(x, cpue_method = "per_hour",
                                                   by = NULL, ...))$n_hauls
  expect_equal(run() - run(no_oxygen_dur = NULL), n_zero)
})
