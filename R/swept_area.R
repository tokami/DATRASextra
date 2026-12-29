
## Main functions ----------------------------------------------------------------


##' Add swept-area estimates to a `datras_raw` object
##'
##' Compute haul-level swept-area estimates for a `datras_raw` / `DATRASraw`
##' object using one of the supported methods.
##'
##' This function is a wrapper around an internal simple swept-area function and
##' [add_swept_area_fishglob()]. It allows users to choose between a simple
##' rule-based approach and the FishGlob workflow.
##'
##' @param x A `datras_raw` object.
##' @param method Character string specifying the method used to calculate swept
##'   area. Must be either `"simple"` (default) or `"fishglob"`.
##' @param min_speed Minimum plausible ground speed. Values below this threshold
##'   are treated as missing. Only used when `method = "simple"`. Defaults to
##'   `1`.
##' @param min_dist Minimum plausible towing distance. Values below this
##'   threshold are treated as missing. Only used when `method = "simple"`.
##'   Defaults to `0`.
##' @param max_dist_dev Maximum relative deviation allowed between recorded
##'   distance and distance reconstructed from `HaulDur` and `GroundSpeed`.
##'   Distances with larger deviations are treated as missing. Only used when
##'   `method = "simple"`. Defaults to `0.2`.
##' @param impute_missing Deprecated and without effect: `method = "simple"`
##'   always imputes missing values, and flags them in `SweptArea_imputed`.
##' @param width Character string specifying which spread column to use as trawl
##'   width. Must be either `"WingSpread"` (default) or `"DoorSpread"`. Only
##'   used when `method = "simple"`; ignored for `method = "fishglob"`.
##' @param verbose Logical. If `TRUE` (default) and `method = "simple"`, print a
##'   summary of swept-area missingness and imputation by survey and gear.
##' @param full_report Logical. If `TRUE`, the printed and attached summary also
##'   includes per-column missingness counts (`na_DoorSpread`, `na_WingSpread`,
##'   `na_Distance`, `na_HaulDur`, `na_GroundSpeed`) for the original input
##'   columns. Only used when `method = "simple"`. Defaults to `FALSE`.
##' @param no_oxygen_dur Tow duration in minutes assumed for hauls with
##'   `HaulVal == "N"` (no oxygen, BITS only). Defaults to `7.5`. Use `NULL` for
##'   the recorded distance and duration. Only used when `method = "simple"`.
##'
##' @details
##' If `method = "simple"`, swept area is calculated using a simple rule-based
##' approach that applies basic plausibility filters, gear-specific median
##' imputations, and a direct distance-times-width calculation. A per-haul
##' logical column `SweptArea_imputed` is added to `HH`, and a survey-by-gear
##' summary of missingness and imputation is attached as
##' `attr(x, "swept_area_summary")` (and printed when `verbose = TRUE`).
##'
##' If `method = "fishglob"`, swept area is calculated using
##' [add_swept_area_fishglob()], which follows the FishGlob workflow based on
##' survey-specific spread models and hierarchical fallback rules. FishGlob has no
##' spread models for beam trawl surveys, so beam trawl hauls without a recorded
##' `WingSpread` get `NA`; use `method = "simple"` for these.
##'
##' Hauls without oxygen (`HaulVal == "N"`) were often not towed, and are recorded
##' with a duration of 0 min or of a standard tow, depending on the country. A
##' swept area of 0 gives an undefined catch rate, so that these hauls would be
##' lost from indices, although their zero catch is real. `method = "simple"`
##' therefore reconstructs their distance from `no_oxygen_dur`, and flags them in
##' `SweptArea_imputed`. `HaulDur` itself is not changed. A warning is given when
##' any swept area is 0.
##'
##' With both methods, the swept area of double beam trawls (`GearEx == "DB"`),
##' where the catches of two beam trawls are added, is doubled.
##'
##' @return A `datras_raw` object with swept-area estimates added.
##'
##' @seealso [add_swept_area_fishglob()]
##'
##' @examples
##' \dontrun{
##' ## Simple swept-area estimation
##' x <- add_swept_area(x)
##'
##' ## FishGlob workflow
##' x <- add_swept_area(x, method = "fishglob")
##'
##' ## Simple method with stricter filters
##' x <- add_swept_area(x, method = "simple", min_speed = 2,
##'                     max_dist_dev = 0.1)
##' }
##'
##' @export
add_swept_area <- function(x,
                           method = "simple",
                           min_speed = 1,
                           min_dist = 0,
                           max_dist_dev = 0.2,
                           impute_missing = FALSE,
                           width = "WingSpread",
                           verbose = TRUE,
                           full_report = FALSE,
                           no_oxygen_dur = 7.5) {

  .check_class_datras(x)

  if (!missing(impute_missing))
    warning("`impute_missing` is deprecated and has no effect: missing values ",
            "are always imputed with method = \"simple\".", call. = FALSE)

  if (method == "simple") {

    x <- add_swept_area_simple(x,
                               min_speed = min_speed,
                               min_dist = min_dist,
                               max_dist_dev = max_dist_dev,
                               width = width,
                               verbose = verbose,
                               full_report = full_report,
                               no_oxygen_dur = no_oxygen_dur)

  } else if (method == "fishglob") {

    if (!missing(width) && width != "WingSpread")
      message("The 'width' argument is ignored when method = \"fishglob\".")
    if (!missing(no_oxygen_dur))
      message("The 'no_oxygen_dur' argument is ignored when method = \"fishglob\".")
    x <- add_swept_area_fishglob(x)

  } else stop("Unknown method. Use 'simple' or 'fishglob'.")

  n_zero <- sum(x[["HH"]]$SweptArea == 0, na.rm = TRUE)
  if (n_zero > 0)
    warning(n_zero, " haul(s) have a swept area of 0 (distance or duration of 0). ",
            "Their catch per swept area is not finite, and they are dropped from ",
            "indices per swept area.", call. = FALSE)

  return(x)
}




##' Add simple swept-area estimates to a `datras_raw` object
##'
##' Compute haul-level swept-area estimates from towing distance and trawl width
##' using a simple rule-based approach.
##'
##' The function uses recorded `WingSpread` where available, applies a series of
##' basic plausibility filters and gear-specific corrections, imputes missing
##' values from gear-level medians, reconstructs towing distance when needed
##' from `HaulDur` and `GroundSpeed`, and returns two swept-area estimates.
##'
##' @param x A `datras_raw` object.
##' @param min_speed Minimum plausible ground speed. Values below this threshold
##'   are treated as missing. Defaults to `1`.
##' @param min_dist Minimum plausible towing distance. Values below this
##'   threshold are treated as missing. Defaults to `0`.
##' @param max_dist_dev Maximum relative deviation allowed between recorded
##'   distance and distance reconstructed from `HaulDur` and `GroundSpeed`.
##'   Distances with larger deviations are treated as missing. Defaults to `0.2`.
##' @param width Character string specifying which spread column to use as trawl
##'   width. Must be either `"WingSpread"` (default) or `"DoorSpread"`. Use
##'   `"DoorSpread"` for surveys that record door spread but not wing spread.
##'   Note that the fixed beam-trawl widths and the gear-specific plausibility
##'   bounds are only applied when `width = "WingSpread"`.
##' @param verbose Logical. If `TRUE` (default), print a summary of swept-area
##'   missingness and imputation by survey and gear.
##' @param full_report Logical. If `TRUE`, the summary also includes per-column
##'   missingness counts (`na_DoorSpread`, `na_WingSpread`, `na_Distance`,
##'   `na_HaulDur`, `na_GroundSpeed`) for the original input columns. Defaults
##'   to `FALSE`.
##' @param no_oxygen_dur Tow duration in minutes assumed for hauls with
##'   `HaulVal == "N"` (no oxygen), or `NULL` to use the recorded values.
##'
##' @details
##' Swept area is calculated in \eqn{km^2} as:
##' \deqn{
##'   SweptArea = Spread \times Distance \times 10^{-6}
##' }
##' where \eqn{Spread} is taken from the column selected by `width` (in metres)
##' and \eqn{Distance} is in metres.
##'
##' A second estimate, `SweptArea_median`, is also returned. This uses a
##' gear-specific median spread rather than the haul-specific recorded or
##' imputed spread:
##' \deqn{
##'   SweptArea\_median = Spread\_median \times Distance \times 10^{-6}
##' }
##'
##' For double beam trawls (beam trawl gear codes with `GearEx == "DB"`), the
##' catches of two beam trawls are added, so both estimates are multiplied by
##' two. The spread columns keep the width of a single beam.
##'
##' The function applies the following steps:
##' \itemize{
##'   \item removes implausible values of `GroundSpeed`, `Distance`, and the
##'   selected spread column,
##'   \item removes distance values that differ too much from reconstructed
##'   distance based on speed and haul duration,
##'   \item discards the distance of hauls without oxygen (`HaulVal == "N"`), so
##'   that it is reconstructed from `no_oxygen_dur`,
##'   \item when `width = "WingSpread"`: applies fixed widths for selected beam
##'   trawl gear codes,
##'   \item imputes missing spread values using gear-specific medians,
##'   \item imputes missing ground speed using gear-specific medians; for gears
##'   without any recorded ground speed, the median speed implied by the
##'   distance and duration of the other hauls of the gear is used for the
##'   distance (`GroundSpeed` stays missing),
##'   \item reconstructs missing towing distance from haul duration and ground
##'   speed,
##'   \item doubles the swept area of double beam trawls (`GearEx == "DB"`).
##' }
##'
##' @return A `datras_raw` object with the following fields added to `HH`:
##' \itemize{
##'   \item `SweptArea`: swept area in \eqn{km^2} based on haul-specific spread,
##'   \item `SweptArea_median`: swept area in \eqn{km^2} based on gear-specific median spread,
##'   \item `SweptArea_imputed`: logical flag, `TRUE` when the spread and/or
##'   towing distance used for that haul was imputed.
##' }
##' A survey-by-gear summary is attached as `attr(x, "swept_area_summary")`,
##' with columns `survey`, `gear`, `n_records`, `n_imputed`, `prop_imputed`, and
##' `n_NA` / `prop_NA` (hauls whose `SweptArea` is still `NA` after imputation,
##' e.g. gears that cannot be imputed). When `full_report = TRUE`, per-column
##' missingness counts (`na_DoorSpread`, `na_WingSpread`, `na_Distance`,
##' `na_HaulDur`, `na_GroundSpeed`) of the original input columns are appended.
##'
##' @seealso [add_swept_area()], [add_swept_area_fishglob()]
##'
##' @keywords internal
add_swept_area_simple <- function(x,
                                  min_speed = 1,
                                  min_dist = 0,
                                  max_dist_dev = 0.2,
                                  width = "WingSpread",
                                  verbose = TRUE,
                                  full_report = FALSE,
                                  no_oxygen_dur = 7.5) {

  .check_class_datras(x)

  width <- match.arg(width, c("WingSpread", "DoorSpread"))

  .check_no_oxygen_dur(no_oxygen_dur)

  if (!width %in% names(x[["HH"]]))
    stop("Column '", width, "' not found in x[['HH']]. ",
         "Check names(x[['HH']]) to see available columns.")

  ## Capture original missingness of the key input columns (before any
  ## filtering / imputation) for the optional full report.
  raw_na <- list()
  for (col in c("DoorSpread", "WingSpread", "Distance", "HaulDur", "GroundSpeed")) {
    if (col %in% names(x[["HH"]]))
      raw_na[[paste0("na_", col)]] <- is.na(x[["HH"]][[col]])
  }

  x$GroundSpeed[ x$GroundSpeed < min_speed ] <- NA
  x$Distance[ x$Distance < min_dist ] <- NA
  x[["HH"]][[width]][ x[["HH"]][[width]] <= 0 ] <- NA

  if (width == "WingSpread") {
    x$WingSpread[ x$Gear == "GOV" & ( x$WingSpread < 5 | x$WingSpread > 40 ) ] <- NA
  }

  ## Remove some distance outliers
  Distance2 <- (x$HaulDur / 60 * 1852 * x$GroundSpeed)
  badDist <- abs((x$Distance - Distance2)/x$Distance) > max_dist_dev
  x$Distance[ badDist ] <- NA

  ## Hauls without oxygen: the distance is reconstructed from an assumed
  ## duration. HaulDur in HH is not changed.
  haul_dur <- .tow_duration(x[["HH"]], no_oxygen_dur)
  if (!is.null(no_oxygen_dur) && "HaulVal" %in% names(x[["HH"]])) {
    no_oxy <- which(x[["HH"]]$HaulVal %in% "N")
    x[["HH"]]$Distance[no_oxy] <- NA
  }

  if (width == "WingSpread") {
    ## Beam trawl "wing spreads"
    x$WingSpread[x$Gear == "BT12"]   <- 12
    x$WingSpread[x$Gear == "BT8"]    <- 8
    x$WingSpread[x$Gear == "BT4A"]   <- 4
    x$WingSpread[x$Gear == "BT7"]    <- 7
    x$WingSpread[x$Gear == "BT4AI"]  <- 4
    x$WingSpread[x$Gear == "BT4S"]   <- 4
    x$WingSpread[x$Gear == "BT4P"]   <- 4
    x$WingSpread[x$Gear == "BT6"]    <- 6
    x$WingSpread[x$Gear == "BT3"]    <- 3
  }

  ## Track which spread values are missing before imputation
  miss_w <- is.na(x[["HH"]][[width]])

  ## Impute missing spread values (median within gear)
  x2 <- x[["HH"]]
  if (sum(!is.na(x2[[width]])) > 0) {
    wtab <- aggregate(x2[[width]], list(Gear = x2$Gear), FUN = median, na.rm = TRUE)
    names(wtab)[2] <- width
    for (i in 1:nrow(wtab)) {
      sel <- which(x$Gear == wtab$Gear[i] & is.na(x[["HH"]][[width]]))
      x[["HH"]][[width]][ sel ] <- wtab[[width]][i]
    }
    if (width == "WingSpread") x$WingSpread2 <- NULL
  } else {
    stop("All ", width, " values are NA. Cannot calculate swept area, ",
         "please check x[['HH']]$", width, ".")
  }

  ## Spread values that were missing and have now been imputed
  imp_w <- miss_w & !is.na(x[["HH"]][[width]])

  ## Gear-level median spread (more robust against recording errors)
  spread_med <- paste0(width, ".median")
  x[["HH"]][[spread_med]] <- x[["HH"]][[width]]
  for (i in 1:nrow(wtab)) {
    sel <- which(x$Gear == wtab$Gear[i])
    x[["HH"]][[spread_med]][ sel ] <- wtab[[width]][i]
  }

  ## Track which distances are missing before imputation
  miss_d <- is.na(x[["HH"]]$Distance)

  ## Impute missing distances
  if (any(is.na(x$Distance))) {

    ## Impute missing ground speeds (median within gear)
    hh <- x[["HH"]]
    gears <- as.character(hh$Gear)
    speed <- hh$GroundSpeed
    med_speed <- tapply(speed, gears, median, na.rm = TRUE)
    miss_s <- is.na(speed)
    speed[miss_s] <- med_speed[gears[miss_s]]
    x$GroundSpeed <- speed

    ## Gears without any recorded ground speed: median of the speed implied by
    ## the hauls of the gear with both distance and haul duration. Only used for
    ## the distance, not written to GroundSpeed.
    implied <- hh$Distance / (hh$HaulDur / 60 * 1852)
    implied[!is.finite(implied) | implied < min_speed] <- NA
    med_implied <- tapply(implied, gears, median, na.rm = TRUE)
    miss_s <- is.na(speed)
    speed[miss_s] <- med_implied[gears[miss_s]]

    ## Impute missing distances
    noDist <- which( is.na(x$Distance) )
    x$Distance[ noDist ] <- (haul_dur[noDist] / 60 * 1852 * speed[noDist])
  }

  ## Distances that were missing and have now been imputed
  imp_d <- miss_d & !is.na(x[["HH"]]$Distance)

  ## Applied here rather than to the spread, so that the gear medians do not
  ## depend on the mix of single and double beam hauls.
  n_beams <- .n_beams(x[["HH"]])

  x$SweptArea <- x[["HH"]][[width]] * n_beams * x$Distance * 1e-6
  x$SweptArea_median <- x[["HH"]][[spread_med]] * n_beams * x$Distance * 1e-6

  ## Per-haul flags: swept-area imputed, and still missing after imputation
  sa_imputed <- imp_w | imp_d
  sa_na      <- is.na(x[["HH"]]$SweptArea)
  x[["HH"]]$SweptArea_imputed <- sa_imputed

  ## Summary of remaining missingness and imputation by survey and gear
  sa_summary <- .swept_area_summary(x[["HH"]], sa_na, sa_imputed,
                                    extra_na = if (isTRUE(full_report)) raw_na else NULL)
  attr(x, "swept_area_summary") <- sa_summary
  attr(x, "swept_area_unit") <- "km^2"
  if (isTRUE(verbose)) {
    cat("Swept-area missingness and imputation by survey and gear:\n")
    print(sa_summary, row.names = FALSE)
  }

  return(x)
}


## Internal functions ------------------------------------------------------------

.check_no_oxygen_dur <- function(no_oxygen_dur) {
  if (!is.null(no_oxygen_dur) &&
        !(is.numeric(no_oxygen_dur) && length(no_oxygen_dur) == 1 &&
            is.finite(no_oxygen_dur) && no_oxygen_dur > 0))
    stop("`no_oxygen_dur` must be a single positive number (minutes) or NULL.",
         call. = FALSE)
}


## HaulDur, with the assumed duration for hauls without oxygen (HaulVal "N")
.tow_duration <- function(hh, no_oxygen_dur) {
  haul_dur <- hh$HaulDur
  if (!is.null(no_oxygen_dur) && "HaulVal" %in% names(hh))
    haul_dur[hh$HaulVal %in% "N"] <- no_oxygen_dur
  haul_dur
}


## Number of beam trawls towed per haul. For beam trawls, GearEx == "DB" means
## double beam, i.e. catches from two beam trawls added; 1 for all other hauls.
.n_beams <- function(hh) {
  beam_trawls <- c("BT3", "BT4A", "BT4AI", "BT4P", "BT4S", "BT6", "BT7", "BT8",
                   "BT12")
  n_beams <- rep(1, nrow(hh))
  if ("GearEx" %in% names(hh))
    n_beams[hh$Gear %in% beam_trawls & hh$GearEx %in% "DB"] <- 2
  n_beams
}


## Build a survey x gear summary of swept-area missingness and imputation.
## `na` flags hauls whose swept area is still NA after imputation; `imputed`
## flags hauls whose spread and/or distance was imputed. `extra_na` is an
## optional named list of logical vectors (e.g. `na_DoorSpread`) whose per-group
## counts are appended when a full report is requested.
.swept_area_summary <- function(hh, na, imputed, extra_na = NULL) {

  survey <- if ("Survey" %in% names(hh)) as.character(hh$Survey) else NA_character_
  gear   <- if ("Gear"   %in% names(hh)) as.character(hh$Gear)   else NA_character_
  survey[is.na(survey)] <- "<NA>"
  gear[is.na(gear)]     <- "<NA>"

  df <- data.frame(
    survey    = survey,
    gear      = gear,
    n_records = 1L,
    n_imputed = as.integer(imputed),
    n_NA      = as.integer(na),
    stringsAsFactors = FALSE
  )

  ## Optional per-column missingness counts
  for (nm in names(extra_na)) df[[nm]] <- as.integer(extra_na[[nm]])

  count_cols <- setdiff(names(df), c("survey", "gear"))
  agg <- aggregate(df[count_cols], by = list(survey = df$survey, gear = df$gear),
                   FUN = sum)

  agg$prop_imputed <- round(agg$n_imputed / agg$n_records, 3)
  agg$prop_NA      <- round(agg$n_NA / agg$n_records, 3)

  out_cols <- c("survey", "gear", "n_records",
                "n_imputed", "prop_imputed", "n_NA", "prop_NA",
                names(extra_na))
  agg <- agg[, out_cols]
  agg <- agg[order(agg$survey, agg$gear), ]
  rownames(agg) <- NULL
  agg
}
