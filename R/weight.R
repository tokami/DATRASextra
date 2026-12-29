
## Main functions ----------------------------------------------------------------

##' Check and summarize individual weight information in a `datras_raw` object
##'
##' Inspect the length-weight information stored in the `CA` table of a
##' `datras_raw` / `DATRASraw` object.
##'
##' The function filters to positive individual weights, optionally excludes very
##' large lengths or weights, summarizes the observed length and weight
##' distributions, fits a log-log length-weight relationship, and optionally
##' plots the observed data together with the fitted curve.
##'
##' @param x A `datras_raw` object.
##' @param max_length Optional numeric value giving the maximum length in
##'   centimetres to retain for the analysis. Observations above this value are
##'   excluded.
##' @param max_weight Optional numeric value giving the maximum individual weight
##'   in grams to retain for the analysis. Observations above this value are
##'   excluded.
##' @param plot Logical. If `TRUE` (default), produce diagnostic plots of the
##'   observed length-weight relationship and marginal histograms of length and
##'   weight.
##'
##' @details
##' The function first calls [DATRAS::checkSpectrum()] and then works on the `CA`
##' table of the input object.
##'
##' A linear model of the form
##' \deqn{
##'   \log(IndWgt) = \alpha + b \log(L)
##' }
##' is fitted to the filtered observations, where \eqn{L} is the mid length of
##' the measuring class of each record: `LngtCm` (the lower limit of the class)
##' plus half the class width given by `LngtCode` (0.05 cm for `"."`, 0.25 cm
##' for `"0"`, 0.5 cm for `"1"`; 1 cm is assumed when `LngtCode` is missing).
##' This matches the mid lengths of the length bins at which weights are
##' predicted. The corresponding length-weight
##' parameters are returned as:
##' \deqn{
##'   a = \exp(\alpha)
##' }
##' and
##' \deqn{
##'   b
##' }
##'
##' If available, lookup length-weight parameters are also retrieved from
##' `species_info` for comparison.
##'
##' @return The input `datras_raw` object returned invisibly, with a
##' `"weight_check"` attribute attached. That attribute is a list with four
##' elements:
##' \itemize{
##'   \item `lPars`: a data frame with summary statistics for observed lengths,
##'   \item `wPars`: a data frame with summary statistics for observed weights,
##'   \item `parEst`: a data frame with estimated length-weight parameters `a`
##'   and `b`,
##'   \item `parEmp`: a data frame with lookup length-weight parameters `a`
##'   and `b`, if available.
##' }
##'
##' @seealso [check_lengths()]
##'
##' @examples
##'
##' ## Add numbers at length
##' dab <- add_numbers_at_length(dab)
##'
##' dab <- check_weights(dab)
##' attr(dab, "weight_check")$parEst
##'
##' ## Restrict to plausible values
##' dab <- check_weights(dab, max_length = 100, max_weight = 10000)
##'
##' @export
check_weights <- function (x,
                           max_length = NULL,
                           max_weight = NULL,
                           plot = TRUE) {

  .check_class_datras(x)

  if (!.has_numbers_at_length(x)) stop("No numbers at length information found in HH. Did you run 'add_numbers_at_length(x)'?")

  x1 <- subset(x[["CA"]], IndWgt > 0)
  if (!is.null(max_length) && !is.na(max_length) && is.numeric(max_length)) {
    x1 <- x1[x1$LngtCm <= max_length,]
  }
  if (!is.null(max_weight) && !is.na(max_weight) && is.numeric(max_weight)) {
    x1 <- x1[x1$IndWgt <= max_weight,]
  }

  lPars <- data.frame(min = min(x1$LngtCm, na.rm = TRUE),
                      mean = mean(x1$LngtCm, na.rm = TRUE),
                      median = median(x1$LngtCm, na.rm = TRUE),
                      max = max(x1$LngtCm, na.rm = TRUE))

  print("Length statistics:")
  print(round(lPars,2))

  wPars <- data.frame(min = min(x1$IndWgt, na.rm = TRUE),
                      mean = mean(x1$IndWgt, na.rm = TRUE),
                      median = median(x1$IndWgt, na.rm = TRUE),
                      max = max(x1$IndWgt, na.rm = TRUE))

  print("Weight statistics:")
  print(round(wPars,2))

  x1$LngtMid <- .mid_length_cm(x1$LngtCm, x1$LngtCode)
  m = lm(log(IndWgt) ~ log(LngtMid), data = x1)
  cm_breaks <- attr(x, "cm.breaks")
  mid_lengths <- cm_breaks[-length(cm_breaks)] + diff(cm_breaks) / 2
  tmp <- data.frame(LngtMid = mid_lengths)
  tmp$Wgt = exp(predict(m, newdata = tmp))

  if(plot) {

    opar <- par(no.readonly = TRUE)
    on.exit(par(opar), add = TRUE)
    layout(matrix(c(2,0,1,3), 2, 2, byrow = TRUE),
           widths = c(4,1), heights = c(1,4), respect = TRUE)
    par(mar = c(5, 4, 0.25, 0.25))
    plot(x1$LngtMid, x1$IndWgt,
         xlab = "Length [cm]", ylab = "Weight [g]")
    lines(tmp$LngtMid, tmp$Wgt, lwd = 3, col = 4)
    box(lwd = 1.5)
    par(mar = c(0.25, 4, 1, 0.25))
    xhist <- hist(x1$LngtCm, breaks = 30, plot = FALSE)
    barplot(xhist$counts, axes = TRUE, space = 0,
            ylim = c(0, 1.2 * max(xhist$counts)),
            xlab= "", ylab="Counts")
    box(lwd = 1.5)
    par(mar = c(5, 0.25, 0.25, 1))
    xhist <- hist(x1$IndWgt, breaks = 30, plot = FALSE)
    barplot(xhist$counts, axes = TRUE, space = 0, horiz=TRUE,
            xlim = c(0, 1.2 * max(xhist$counts)),
            xlab= "Counts", ylab="")
    box(lwd = 1.5)

  }

  coefs <- coefficients(m)

  a <- unname(exp(coefs[1]))
  b <- unname(coefs[2])

  print("Estimated LW parameters:")
  print(paste0("a = ", round(a,3), " b = ", round(b,3)))

  ## Lookup parameters
  aEmp <- bEmp <- NA
  aphia <- unique(x[["HL"]]$Valid_Aphia)
  if (!is.na(aphia) && length(aphia) == 1) {
    species_info <- .ref_data("species_info")
    if (!is.null(species_info)) {
      ind <- which(species_info$WoRMS_AphiaID == aphia)
      if (!is.na(ind) && length(ind) == 1) {
        aEmp <- species_info$a[ind]
        bEmp <- species_info$b[ind]

        print("Lookup LW parameters in the species_info table:")
        print(paste0("a = ", round(aEmp,3), " b = ", round(bEmp,3)))
      }
    }
  }

  attr(x, "weight_check") <- list(lPars = lPars,
                                   wPars = wPars,
                                   parEst = data.frame(a = a, b = b),
                                   parEmp = data.frame(a = aEmp, b = bEmp))

  return(invisible(x))
}



##' Add weight-at-length estimates to a `datras_raw` object
##'
##' Estimate catch weight from length data and add the resulting weight fields to
##' a `datras_raw` / `DATRASraw` object.
##'
##' The function derives weight-at-length from custom parameters supplied via
##' `lw_pars`, from a log-log model fitted to the `CA` table
##' (`lw_source = "ca"`), or from the built-in `species_info` lookup table
##' (`lw_source = "lookup"`). Custom parameters in `lw_pars` take precedence
##' over `lw_source` for the covered species.
##'
##' @param x A `datras_raw` object.
##' @param max_length Optional numeric value giving the maximum length in
##'   centimetres to retain when fitting the length-weight relationship.
##'   Observations above this value are excluded.
##' @param max_weight Optional numeric value giving the maximum individual
##'   weight in grams to retain when fitting the length-weight relationship.
##'   Observations above this value are excluded.
##' @param weight_unit Unit of the weights added to `HH`: `"kg"` (default) or
##'   `"g"`. The unit is stored in `attr(x, "weight_unit")`.
##' @param lw_unit Units of custom `lw_pars`: `"g_cm"` (weight in g, length in
##'   cm, as in FishBase and `species_info`), `"kg_cm"` (weight in kg, length
##'   in cm) or `"g_mm"` (weight in g, length in mm). `a` is converted to the g
##'   and cm scale; `b` does not depend on the units. If `NULL` (default),
##'   `"g_cm"` is assumed, with a message when `lw_pars` is given. Ignored
##'   without `lw_pars`.
##' @param plus_group Logical. If `TRUE` the mid length of the last length bin
##'   is not taken halfway to its upper limit, which might be `Inf` or
##'   arbitrarily high and result in an unrealistically high weight for that
##'   length bin. Instead the lower limit plus half of the size of the second
##'   last length bin is used. This is also done when the upper limit is `Inf`.
##' @param lw_source Character string specifying the fallback source of
##'   length-weight parameters when `lw_pars` is `NULL` or does not cover a
##'   species. One of `"lookup"` (default, uses `species_info`) or `"ca"`
##'   (fits a log-log model to `CA`).
##' @param lw_pars Optional custom length-weight parameters. Overrides
##'   `lw_source` for the covered species. Accepted forms:
##'   \itemize{
##'     \item A named numeric vector: `c(a = 0.01, b = 3.0)`.
##'     \item A named list: `list(a = 0.01, b = 3.0)`.
##'     \item A data frame with columns `a` and `b` (one row per species when
##'       multiple species are present), and optionally a column `Valid_Aphia`
##'       (or `aphia`) to identify which species each row applies to.
##'   }
##'   When no species identifier column is present, the data must contain
##'   exactly one species; an error is raised otherwise. When a `Valid_Aphia`
##'   column is present, parameters are matched by species, and `lw_source` is
##'   used as a fallback for any species not covered.
##' @param lookup_as_backup Logical. If `TRUE` and `lw_source = "ca"`, the
##'   `species_info` lookup table is used when `CA` data are insufficient.
##'   Default: `FALSE`.
##' @param verbose Logical. If `TRUE` (default), progress messages are printed.
##'
##' @details
##' Weight at length is calculated as \eqn{W = a \times L^b}, where \eqn{L} is
##' the mid-length of each length bin defined by `attr(x, "cm.breaks")`,
##' e.g. 7.5 cm for the bin `[7,8)`.
##'
##' When `lw_source = "ca"`, a linear model
##' \eqn{\log(W) = \alpha + b \log(L)} is fitted to positive individual weights
##' in `CA`, and the resulting parameters are used. Here \eqn{L} is the mid
##' length of the measuring class of each record, i.e. `LngtCm` (the lower
##' limit of the class) plus half the class width given by `LngtCode`, so that
##' fitted and predicted lengths are on the same scale.
##'
##' When `lw_source = "lookup"`, parameters `a` and `b` are taken from the
##' built-in `species_info` table, matched by `Valid_Aphia`.
##'
##' @section Units:
##' Lengths in DATRAS are converted to cm (`LngtCm`) and individual weights in
##' `CA` (`IndWgt`) are in g. The parameters from `CA` and from `species_info`
##' are therefore on the g and cm scale, and so must custom `lw_pars`, unless
##' `lw_unit` says otherwise. Mixing up these units changes the weights about
##' 1000-fold. A warning is therefore given when custom parameters give more
##' than 10 times or less than a tenth of the weight from `species_info` at the
##' median length of the species, or, for species without parameters in
##' `species_info`, when `a` (on the g and cm scale) is outside 1e-4 to 1.
##'
##' The weights in `Wgt` are returned in kg by default (`weight_unit`). With
##' swept area in \eqn{km^2} from [add_swept_area()], `HaulWgt / SweptArea`
##' (see [add_total_weight_by_haul()]) is then the biomass in kg per
##' \eqn{km^2}.
##'
##' @return A `datras_raw` object with the matrix `Wgt` (weight at length per
##'   haul, in `weight_unit`) added to `HH` and the attribute `"weight_unit"`.
##'
##' @seealso [check_weights()], [add_total_weight_by_haul()]
##'
##' @examples
##'
##' ## Add numbers at length
##' dab <- add_numbers_at_length(dab)
##'
##' ## Fitted weight-at-length from CA data
##' x <- add_weight_at_length(dab, lw_source = "ca")
##'
##' ## Lookup weight-at-length from species_info
##' x <- add_weight_at_length(dab, lw_source = "lookup")
##'
##' ## Custom parameters (single species) - named vector
##' x <- add_weight_at_length(dab, lw_pars = c(a = 0.00832, b = 3.09))
##'
##' ## Custom parameters (single species) - data frame
##' x <- add_weight_at_length(dab, lw_pars = data.frame(a = 0.00832, b = 3.09))
##'
##' ## Custom parameters for weight in g and length in mm
##' x <- add_weight_at_length(dab, lw_pars = c(a = 0.00832 / 10^3.09, b = 3.09),
##'                           lw_unit = "g_mm")
##'
##' ## Weights in g instead of kg
##' x <- add_weight_at_length(dab, weight_unit = "g")
##'
##' \dontrun{
##' ## Custom parameters for multiple species
##' pars <- data.frame(
##'   Valid_Aphia = c(127139L, 126436L),
##'   a = c(0.00832, 0.0045),
##'   b = c(3.09, 3.12)
##' )
##' x <- add_weight_at_length(x_multi, lw_pars = pars)
##' }
##'
##' @export
add_weight_at_length <- function(x,
                                 max_length = NULL,
                                 max_weight = NULL,
                                 plus_group = FALSE,
                                 lw_source = c("lookup", "ca"),
                                 lw_pars = NULL,
                                 lookup_as_backup = FALSE,
                                 weight_unit = c("kg", "g"),
                                 lw_unit = NULL,
                                 verbose = TRUE) {

  lw_source <- match.arg(lw_source)
  weight_unit <- match.arg(weight_unit)

  .check_class_datras(x)

  ## Existing HaulWgt / HaulWgtPerMin must be in the same unit as the new Wgt
  x <- .convert_weight_unit(x, weight_unit)

  if (!.has_numbers_at_length(x)) stop("Adding weight at length information requires information about the numbers at length. Did you run 'add_numbers_at_length(x)'?")

  aphia <- unique(x[["HL"]]$Valid_Aphia)
  n_aphia <- length(aphia)

  if (n_aphia == 0) stop("No Aphia ID found in d[['HL']].")

  ## Parse and validate lw_pars
  parsed_pars <- NULL
  has_aphia_col <- FALSE

  if (!is.null(lw_pars)) {
    parsed_pars <- .normalize_lw_pars(lw_pars)
    if (is.null(lw_unit)) {
      message("Assuming that lw_pars are for weight in g and length in cm ",
              "(set 'lw_unit' to change this).")
      lw_unit <- "g_cm"
    }
    lw_unit <- match.arg(lw_unit, c("g_cm", "kg_cm", "g_mm"))
    parsed_pars$a <- .lw_a_to_g_cm(parsed_pars$a, parsed_pars$b, lw_unit)
    has_aphia_col <- "Valid_Aphia" %in% names(parsed_pars)
    .check_lw_pars(x, parsed_pars,
                   if (has_aphia_col) parsed_pars$Valid_Aphia else aphia[1])

    if (!has_aphia_col && n_aphia > 1) {
      stop(
        "lw_pars without a species identifier column cannot be used when the ",
        "data contains multiple species (", n_aphia, " found). Either subset ",
        "the data to a single species first, or supply lw_pars as a data ",
        "frame with a 'Valid_Aphia' (or 'aphia') column."
      )
    }

    if (has_aphia_col) {
      uncovered <- setdiff(aphia, parsed_pars$Valid_Aphia)
      if (length(uncovered) > 0) {
        message(
          "lw_pars does not cover all species in the data. ",
          "Falling back to lw_source = '", lw_source, "' for: ",
          paste(uncovered, collapse = ", ")
        )
      }
    }
  }

  if (verbose && n_aphia > 1) message("Multiple aphia IDs in data set (n = ", n_aphia, "). Calculating weight at length for each and summing them all up.")

  x[["HH"]][["Wgt"]] <- x[["HH"]][["N"]]
  x[["HH"]][["Wgt"]][] <- 0

  warn_msgs <- character()

  for (i in seq_len(n_aphia)) {

    if (verbose && n_aphia > 1) message("Running aphia: ", aphia[i])

    ## Determine whether to use custom lw_pars for this species
    custom_a <- NULL
    custom_b <- NULL

    if (!is.null(parsed_pars)) {
      if (!has_aphia_col) {
        custom_a <- parsed_pars$a
        custom_b <- parsed_pars$b
      } else {
        idx <- match(aphia[i], parsed_pars$Valid_Aphia)
        if (!is.na(idx)) {
          custom_a <- parsed_pars$a[idx]
          custom_b <- parsed_pars$b[idx]
        }
      }
    }

    if (!is.null(custom_a)) {

      Wgt <- withCallingHandlers(
        .get_wgt_one_custom(x, aphia[i], n_aphia, custom_a, custom_b,
                            plus_group, verbose),
        warning = function(w) {
          warn_msgs <<- c(warn_msgs, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      )

    } else if (lw_source == "lookup") {

      Wgt <- withCallingHandlers(
        .get_wgt_one_lookup(x, aphia[i], n_aphia, plus_group, verbose),
        warning = function(w) {
          warn_msgs <<- c(warn_msgs, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      )

    } else {

      Wgt <- withCallingHandlers(
        .get_wgt_one_ca(x, aphia[i], n_aphia,
                        max_length, max_weight, plus_group, verbose),
        warning = function(w) {
          warn_msgs <<- c(warn_msgs, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      )

      if (is.null(Wgt) && isTRUE(lookup_as_backup)) {
        if (isTRUE(verbose)) message("Using lookup info in species_info table.")
        Wgt <- withCallingHandlers(
          .get_wgt_one_lookup(x, aphia[i], n_aphia, plus_group, verbose),
          warning = function(w) {
            warn_msgs <<- c(warn_msgs, conditionMessage(w))
            invokeRestart("muffleWarning")
          }
        )
      }

    }

    if (is.null(Wgt)) {
      if (n_aphia == 1) {
        stop("Couldn't convert length into weight. Check lw_pars, the CA data set, or the species_info lookup table.")
      } else {
        next()
      }
    }

    ind_hh <- match(rownames(Wgt), rownames(x[["HH"]]$Wgt))
    x[["HH"]]$Wgt[ind_hh, ] <- x[["HH"]]$Wgt[ind_hh, ] + Wgt

  }

  ## Weights are calculated (and rounded) in g
  if (weight_unit == "kg") x[["HH"]]$Wgt <- x[["HH"]]$Wgt / 1000
  attr(x, "weight_unit") <- weight_unit

  unique_warns <- unique(warn_msgs)
  if (length(unique_warns) > 0) {
    warning(
      paste(
        "Unique warnings produced in loop:",
        paste(unique_warns, collapse = "\n- "),
        sep = "\n- "
      ),
      call. = FALSE
    )
  }

  return(x)
}



##' Add total haul biomass to `HH`
##'
##' Calculate total biomass by haul and add it to the `HH` component of a
##' `datras_raw` / `DATRASraw` object.
##'
##' Optionally, total biomass can be standardized by haul duration and returned
##' as biomass per minute. Length classes can also be aggregated into coarser
##' bins via `length_cuts`.
##'
##' @param x A `datras_raw` object.
##' @param max_length Optional numeric value giving the maximum length in
##'   centimetres to retain when fitting the length-weight relationship.
##'   Observations above this value are excluded.
##' @param max_weight Optional numeric value giving the maximum individual
##'   weight in grams to retain when fitting the length-weight relationship.
##'   Observations above this value are excluded.
##' @param plus_group Logical. If `TRUE`, all fish at or above the largest
##'   length class are accumulated into that class. Passed to
##'   [add_weight_at_length()].
##' @param weight_unit Unit of `HaulWgt`: `"kg"` (default) or `"g"`. If `Wgt`
##'   is already in `HH` in the other unit (`attr(x, "weight_unit")`), it is
##'   converted. `Wgt` without this attribute (from earlier versions of the
##'   package) is taken to be in g.
##' @param lw_unit Units of custom `lw_pars`, passed to
##'   [add_weight_at_length()].
##' @param lw_source Character string specifying the source of length-weight
##'   parameters. One of `"ca"` or `"lookup"`.
##' @param lw_pars Optional custom length-weight parameters passed to
##'   [add_weight_at_length()]. See that function for the accepted forms.
##' @param length_cuts Optional numeric vector of break points for aggregating
##'   the original length classes into coarser bins. Must be strictly
##'   increasing.
##' @param per_minute Logical. If `TRUE`, add `HaulWgtPerMin`, calculated as
##'   `HaulWgt` divided by haul duration in minutes. If `FALSE`, only `HaulWgt`
##'   is added.
##'
##' @param no_oxygen_dur Tow duration in minutes assumed for hauls with
##'   `HaulVal == "N"` (no oxygen, BITS only) in `HaulWgtPerMin`, as in
##'   [add_swept_area()]. Their recorded duration is often 0, which would give
##'   `NaN` although their zero catch is real. Default `7.5`; `NULL` uses the
##'   recorded duration.
##'
##' @details
##' If weight-at-length information is not already present, the function first
##' calls [add_weight_at_length()] to create `x[["HH"]][["Wgt"]]`. Otherwise the
##' existing `Wgt` is used, and the arguments for the length-weight relationship
##' are ignored with a warning.
##'
##' Weight-at-length is calculated as:
##' \deqn{
##'   W = a \times L^b
##' }
##'
##' Total biomass for each haul is calculated by summing estimated
##' weight-at-length across length classes and is stored in
##' `x[["HH"]][["HaulWgt"]]`.
##'
##' If `length_cuts` is supplied, `HaulWgt` is a matrix with one column per
##' aggregated length bin. Otherwise, `HaulWgt` is a vector with one value per
##' haul.
##'
##' If `per_minute = TRUE`, the function also adds
##' `x[["HH"]][["HaulWgtPerMin"]]`, calculated by dividing `HaulWgt` by
##' `HaulDur`. If `HaulWgt` is a matrix, each row is divided by the corresponding
##' haul duration.
##'
##' @section Units:
##' `HaulWgt` is in kg by default (`weight_unit`), and `HaulWgtPerMin` in kg
##' per minute. With swept area in \eqn{km^2} from [add_swept_area()],
##' `HaulWgt / SweptArea` is the biomass in kg per \eqn{km^2}. See
##' [add_weight_at_length()] for the units of the length-weight parameters.
##'
##' @return A `datras_raw` object with `HaulWgt` added to `HH`. If
##'   `per_minute = TRUE`, `HaulWgtPerMin` is also added.
##'
##' @seealso [add_weight_at_length()]
##'
##' @examples
##' ## Add numbers at length
##' dab <- add_numbers_at_length(dab)
##'
##' ## Add total haul biomass
##' x <- add_total_weight_by_haul(dab)
##'
##' ## Add total haul biomass and biomass per minute
##' x <- add_total_weight_by_haul(dab, per_minute = TRUE)
##'
##' ## Use length-weight parameters from the species_info table
##' x <- add_total_weight_by_haul(dab, lw_source = "lookup")
##'
##' ## Biomass per swept area in kg per km^2
##' \dontrun{
##' x <- add_swept_area(x)
##' x[["HH"]]$CPUE_W <- x[["HH"]]$HaulWgt / x[["HH"]]$SweptArea
##' }
##'
##' @export
add_total_weight_by_haul <- function(x,
                                     max_length = NULL,
                                     max_weight = NULL,
                                     plus_group = FALSE,
                                     lw_source = c("lookup", "ca"),
                                     lw_pars = NULL,
                                     length_cuts = NULL,
                                     per_minute = FALSE,
                                     weight_unit = c("kg", "g"),
                                     lw_unit = NULL,
                                     no_oxygen_dur = 7.5) {

  ## Before match.arg(), which makes lw_source count as supplied
  lw_supplied <- c(lw_pars = !is.null(lw_pars), lw_unit = !is.null(lw_unit),
                   lw_source = !missing(lw_source),
                   max_length = !is.null(max_length),
                   max_weight = !is.null(max_weight),
                   plus_group = !missing(plus_group))
  lw_source <- match.arg(lw_source)
  weight_unit <- match.arg(weight_unit)

  .check_class_datras(x)
  .check_no_oxygen_dur(no_oxygen_dur)

  if (!.has_weight_at_length(x)) {
    x <- add_weight_at_length(x,
                              max_length = max_length,
                              max_weight = max_weight,
                              plus_group = plus_group,
                              lw_source = lw_source,
                              lw_pars = lw_pars,
                              weight_unit = weight_unit,
                              lw_unit = lw_unit)
  } else {
    if (any(lw_supplied)) {
      warning("'Wgt' is already in HH, so ",
              paste0("'", names(lw_supplied)[lw_supplied], "'",
                     collapse = ", "),
              " ignored. Call add_weight_at_length() first to recompute ",
              "the weight at length.", call. = FALSE)
    }
    x <- .convert_weight_unit(x, weight_unit)
  }

  if (!is.null(length_cuts)) {

    stopifnot(is.numeric(length_cuts))
    stopifnot(length(length_cuts) > 1L)
    stopifnot(all(diff(length_cuts) > 0))

    old_breaks <- attr(x, "cm.breaks")
    x[["HH"]][["HaulWgt"]] <- .aggregate_length_bins(
      mat = x[["HH"]][["Wgt"]],
      old_breaks = old_breaks,
      new_breaks = length_cuts
    )

  } else {

    x[["HH"]][["HaulWgt"]] <- rowSums(x[["HH"]][["Wgt"]], na.rm = TRUE)

  }


  if (isTRUE(per_minute)) {
    haul_dur <- .tow_duration(x[["HH"]], no_oxygen_dur)
    if (inherits(x[["HH"]][["HaulWgt"]], "matrix")) {
      x[["HH"]][["HaulWgtPerMin"]] <- sweep(
        x[["HH"]][["HaulWgt"]],
        MARGIN = 1,
        STATS = haul_dur,
        FUN = "/"
      )
    } else {
      x[["HH"]][["HaulWgtPerMin"]] <- x[["HH"]][["HaulWgt"]] / haul_dur
    }
  }

  x
}



## Internal functions ------------------------------------------------------------

.normalize_lw_pars <- function(lw_pars) {
  if (is.numeric(lw_pars) && !is.data.frame(lw_pars)) {
    lw_pars <- as.list(lw_pars)
  }
  if (is.list(lw_pars) && !is.data.frame(lw_pars)) {
    lw_pars <- as.data.frame(lw_pars)
  }
  if (!is.data.frame(lw_pars)) {
    stop("lw_pars must be a named numeric vector, named list, or data frame.")
  }
  if (!all(c("a", "b") %in% names(lw_pars))) {
    stop("lw_pars must contain elements or columns named 'a' and 'b'.")
  }
  if ("aphia" %in% names(lw_pars) && !"Valid_Aphia" %in% names(lw_pars)) {
    names(lw_pars)[names(lw_pars) == "aphia"] <- "Valid_Aphia"
  }
  lw_pars
}


.get_wgt_one_custom <- function(x, aphia, n_aphia, a, b,
                                plus_group = FALSE, verbose = TRUE) {
  xsub <- subset(x, Valid_Aphia == aphia)

  cm_breaks <- attr(x, "cm.breaks")
  nl <- length(cm_breaks)
  dls <- diff(cm_breaks)
  mid_lengths <- cm_breaks[-nl] + dls / 2
  nml <- length(mid_lengths)

  if (is.infinite(cm_breaks[nl]) || isTRUE(plus_group)) {
    mid_lengths[nml] <- cm_breaks[nl - 1] + dls[nml - 1] / 2
  }

  LW <- a * mid_lengths ^ b

  if (n_aphia > 1) {
    xsub <- add_numbers_at_length(xsub,
                                  cm_breaks = cm_breaks,
                                  by = cm_breaks[2] - cm_breaks[1])
  }

  Wgt <- sweep(xsub[["HH"]]$N, 2, LW, "*")
  round(Wgt, 3)
}


## Convert the length-weight parameter a to weight in g and length in cm.
## W = a * L^b: with L in mm, W = a * (10 L_cm)^b = (a * 10^b) * L_cm^b.
.lw_a_to_g_cm <- function(a, b, lw_unit) {
  switch(lw_unit,
         g_cm = a,
         kg_cm = a * 1000,
         g_mm = a * 10^b)
}

## Warn about custom length-weight parameters (a on the g and cm scale) that
## suggest wrong units. A mix-up of kg and g, or of mm and cm, changes the
## weight about 1000-fold, but a stays within the range of real values (a
## typical a of 0.0076 becomes about 7.6e-6, while real values go down to
## 1e-5). Hence, where species_info has a and b for the species, compare the
## weight at the median length in HL with that from species_info; otherwise
## check the range of a.
.check_lw_pars <- function(x, pars, aphia, max_ratio = 10,
                           lower = 1e-4, upper = 1) {
  species_info <- .ref_data("species_info")
  msgs <- character()
  for (i in seq_len(nrow(pars))) {
    a <- pars$a[i]
    b <- pars$b[i]
    if (is.na(a) || is.na(b)) next
    j <- match(aphia[i], species_info$WoRMS_AphiaID)
    a_ref <- if (is.na(j)) NA else species_info$a[j]
    b_ref <- if (is.na(j)) NA else species_info$b[j]
    len <- x[["HL"]]$LngtCm[x[["HL"]]$Valid_Aphia %in% aphia[i]]
    len <- stats::median(len[is.finite(len) & len > 0])
    if (!is.na(a_ref) && !is.na(b_ref) && is.finite(len)) {
      ratio <- (a * len^b) / (a_ref * len^b_ref)
      if (ratio > max_ratio || ratio < 1 / max_ratio) {
        msgs <- c(msgs, sprintf(
          paste0("Aphia %s: lw_pars give %s times the weight of species_info ",
                 "at %s cm (a = %s, b = %s on the g and cm scale)."),
          aphia[i], signif(ratio, 2), signif(len, 3), signif(a, 3),
          signif(b, 3)))
      }
    } else if (a < lower || a > upper) {
      msgs <- c(msgs, sprintf(
        "Aphia %s: a = %s is outside %s - %s on the g and cm scale.",
        aphia[i], signif(a, 3), lower, upper))
    }
  }
  if (length(msgs) > 0) {
    warning("Implausible length-weight parameters; check the units of ",
            "lw_pars and 'lw_unit':\n- ", paste(msgs, collapse = "\n- "),
            call. = FALSE)
  }
  invisible(length(msgs) == 0)
}

## Weight units and their size in g
.weight_units <- c(g = 1, kg = 1000)

## Columns of HH holding weights in attr(x, "weight_unit")
.weight_cols <- c("Wgt", "HaulWgt", "HaulWgtPerMin")

## Factor converting weights from unit 'from' to unit 'to'
.weight_factor <- function(from, to) {
  bad <- setdiff(c(from, to), names(.weight_units))
  if (length(bad) > 0) {
    stop("Unknown weight unit: ", paste0("'", bad, "'", collapse = ", "),
         ". Use one of ", paste0("'", names(.weight_units), "'", collapse = ", "),
         ".", call. = FALSE)
  }
  unname(.weight_units[from] / .weight_units[to])
}

## Convert the weight columns of HH to unit 'to' and set attr "weight_unit".
## Objects without weight columns are returned unchanged. Weight columns
## without the attribute come from earlier versions, which used g.
.convert_weight_unit <- function(x, to, verbose = TRUE) {
  cols <- intersect(.weight_cols, names(x[["HH"]]))
  if (length(cols) == 0L) return(x)
  from <- attr(x, "weight_unit")
  if (is.null(from)) {
    if (isTRUE(verbose)) {
      message("No attribute 'weight_unit': assuming that ",
              paste0("'", cols, "'", collapse = ", "),
               " in HH are in g (the unit of earlier versions).")
    }
    from <- "g"
  }
  f <- .weight_factor(from, to)
  if (f != 1) {
    for (col in cols) x[["HH"]][[col]] <- x[["HH"]][[col]] * f
  }
  attr(x, "weight_unit") <- to
  x
}


.has_weight_at_length <- function(x) {
  !is.null(x[["HH"]][["Wgt"]]) && is.matrix(x[["HH"]][["Wgt"]])
}


.get_wgt_one_lookup <- function(x, aphia, n_aphia,
                                plus_group = FALSE, verbose = TRUE) {

  xsub <- subset(x, Valid_Aphia == aphia)

  species_info <- .ref_data("species_info")
  ind <- match(aphia, species_info$WoRMS_AphiaID)

  if(length(ind) > 1) {
    txt <- "More than one matching Aphia ID found in species_info. Did you modify species_info? Please make sure to have unique Aphia IDs in species_info."
    if (n_aphia == 1) {
      stop(txt)
    } else {
      if (verbose) message(txt, " Skipping: ", aphia)
      return(NULL)
    }
  }

  if(length(ind) == 0) stop("Aphia ID could not be matched in species_info. Please make sure your species is in species_info.")

  a <- species_info$a[ind]
  b <- species_info$b[ind]

  if(is.na(a) || !is.numeric(a)) {
    txt <- "Matched a in species_info is NA or not numeric! Please check the value!"
    if (n_aphia == 1) {
      stop(txt)
    } else {
      if (verbose) message(txt, " Skipping: ", aphia)
      return(NULL)
    }
  }
  if(is.na(b) || !is.numeric(b)) {
    txt <- "Matched b in species_info is NA or not numeric! Please check the value!"
    if (n_aphia == 1) {
      stop(txt)
    } else {
      if (verbose) message(txt, " Skipping: ", aphia)
      return(NULL)
    }
  }

  cm_breaks = attr(x, "cm.breaks")
  nl <- length(cm_breaks)
  dls <- diff(cm_breaks)
  mid_lengths <- cm_breaks[-nl] + dls / 2
  nml <- length(mid_lengths)

  if (is.infinite(cm_breaks[nl]) || isTRUE(plus_group)) {
    mid_lengths[nml] <- cm_breaks[nl - 1] + dls[nml - 1] / 2
  }

  LW <- a * mid_lengths ^ b

  if (n_aphia > 1) {
    xsub <- add_numbers_at_length(xsub,
                                  cm_breaks = cm_breaks,
                                  by = cm_breaks[2] - cm_breaks[1])
  }

  Wgt <- sweep(xsub[["HH"]]$N, 2, LW, "*")

  round(Wgt, 3)
}


.get_wgt_one_ca <- function(x, aphia, n_aphia,
                            max_length, max_weight,
                            plus_group,
                            verbose = TRUE) {

  xsub <- subset(x, Valid_Aphia == aphia)

  if (is.null(xsub[["CA"]]) || nrow(xsub[["CA"]]) < 1) {
    if(isTRUE(verbose)) message("CA not available.")
    return(NULL)
  }

  x1 <- subset(xsub[["CA"]], IndWgt > 0)
  if (!is.null(max_length) && !is.na(max_length) && is.numeric(max_length)) {
    x1 <- x1[x1$LngtCm <= max_length,]
  }
  if (!is.null(max_weight) && !is.na(max_weight) && is.numeric(max_weight)) {
    x1 <- x1[x1$IndWgt <= max_weight,]
  }

  if (nrow(x1) < 3) {
    if(isTRUE(verbose)) message("Less than 3 observations in CA")
    return(NULL)
  }

  x1$LngtCm <- .mid_length_cm(x1$LngtCm, x1$LngtCode)
  m <- lm(log(IndWgt) ~ log(LngtCm), data = x1)
  cm_breaks <- attr(x, "cm.breaks")
  nl <- length(cm_breaks)
  dls <- diff(cm_breaks)
  mid_lengths <- cm_breaks[-nl] + dls / 2
  nml <- length(mid_lengths)

  if (is.infinite(cm_breaks[nl]) || isTRUE(plus_group)) {
    mid_lengths[nml] <- cm_breaks[nl-1] + dls[nml-1] / 2
  } else if (cm_breaks[nl] > 1.2 * max(x[["CA"]]$LngtCm, na.rm = TRUE)) {
    warning("The upper limit of the largest length bin is more than 20% larger than the largest length measurement in CA. The weight calculation uses the mid length of this wide bin, which might result in unrealistically high weights. Is the largest length bin a plus group? Then consider, setting plus_group = TRUE.")
  }


  tmp <- x[["CA"]][1:length(mid_lengths), ]
  tmp$LngtCm <- mid_lengths
  tmp$Wgt <- exp(predict(m, newdata = tmp))
  LW <- tmp$Wgt

  if (n_aphia > 1) {
    xsub <- add_numbers_at_length(xsub,
                                  cm_breaks = cm_breaks,
                                  by = cm_breaks[2] -
                                    cm_breaks[1])
  }

  Wgt <- sweep(xsub[["HH"]]$N, 2, LW, "*")

  round(Wgt, 3)
}
