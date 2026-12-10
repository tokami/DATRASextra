# Add weight-at-length estimates to a `datras_raw` object

Estimate catch weight from length data and add the resulting weight
fields to a `datras_raw` / `DATRASraw` object.

## Usage

``` r
add_weight_at_length(
  x,
  max_length = NULL,
  max_weight = NULL,
  plus_group = FALSE,
  lw_source = c("lookup", "ca"),
  lw_pars = NULL,
  lookup_as_backup = FALSE,
  weight_unit = c("kg", "g"),
  lw_unit = NULL,
  verbose = TRUE
)
```

## Arguments

- x:

  A `datras_raw` object.

- max_length:

  Optional numeric value giving the maximum length in centimetres to
  retain when fitting the length-weight relationship. Observations above
  this value are excluded.

- max_weight:

  Optional numeric value giving the maximum individual weight in grams
  to retain when fitting the length-weight relationship. Observations
  above this value are excluded.

- plus_group:

  Logical. If `TRUE` the mid length of the last length bin is not taken
  halfway to its upper limit, which might be `Inf` or arbitrarily high
  and result in an unrealistically high weight for that length bin.
  Instead the lower limit plus half of the size of the second last
  length bin is used. This is also done when the upper limit is `Inf`.

- lw_source:

  Character string specifying the fallback source of length-weight
  parameters when `lw_pars` is `NULL` or does not cover a species. One
  of `"lookup"` (default, uses `species_info`) or `"ca"` (fits a log-log
  model to `CA`).

- lw_pars:

  Optional custom length-weight parameters. Overrides `lw_source` for
  the covered species. Accepted forms:

  - A named numeric vector: `c(a = 0.01, b = 3.0)`.

  - A named list: `list(a = 0.01, b = 3.0)`.

  - A data frame with columns `a` and `b` (one row per species when
    multiple species are present), and optionally a column `Valid_Aphia`
    (or `aphia`) to identify which species each row applies to.

  When no species identifier column is present, the data must contain
  exactly one species; an error is raised otherwise. When a
  `Valid_Aphia` column is present, parameters are matched by species,
  and `lw_source` is used as a fallback for any species not covered.

- lookup_as_backup:

  Logical. If `TRUE` and `lw_source = "ca"`, the `species_info` lookup
  table is used when `CA` data are insufficient. Default: `FALSE`.

- weight_unit:

  Unit of the weights added to `HH`: `"kg"` (default) or `"g"`. The unit
  is stored in `attr(x, "weight_unit")`.

- lw_unit:

  Units of custom `lw_pars`: `"g_cm"` (weight in g, length in cm, as in
  FishBase and `species_info`), `"kg_cm"` (weight in kg, length in cm)
  or `"g_mm"` (weight in g, length in mm). `a` is converted to the g and
  cm scale; `b` does not depend on the units. If `NULL` (default),
  `"g_cm"` is assumed, with a message when `lw_pars` is given. Ignored
  without `lw_pars`.

- verbose:

  Logical. If `TRUE` (default), progress messages are printed.

## Value

A `datras_raw` object with the matrix `Wgt` (weight at length per haul,
in `weight_unit`) added to `HH` and the attribute `"weight_unit"`.

## Details

The function derives weight-at-length from custom parameters supplied
via `lw_pars`, from a log-log model fitted to the `CA` table
(`lw_source = "ca"`), or from the built-in `species_info` lookup table
(`lw_source = "lookup"`). Custom parameters in `lw_pars` take precedence
over `lw_source` for the covered species.

Weight at length is calculated as \\W = a \times L^b\\, where \\L\\ is
the mid-length of each length bin defined by `attr(x, "cm.breaks")`,
e.g. 7.5 cm for the bin `[7,8)`.

When `lw_source = "ca"`, a linear model \\\log(W) = \alpha + b \log(L)\\
is fitted to positive individual weights in `CA`, and the resulting
parameters are used. Here \\L\\ is the mid length of the measuring class
of each record, i.e. `LngtCm` (the lower limit of the class) plus half
the class width given by `LngtCode`, so that fitted and predicted
lengths are on the same scale.

When `lw_source = "lookup"`, parameters `a` and `b` are taken from the
built-in `species_info` table, matched by `Valid_Aphia`.

## Units

Lengths in DATRAS are converted to cm (`LngtCm`) and individual weights
in `CA` (`IndWgt`) are in g. The parameters from `CA` and from
`species_info` are therefore on the g and cm scale, and so must custom
`lw_pars`, unless `lw_unit` says otherwise. Mixing up these units
changes the weights about 1000-fold. A warning is therefore given when
custom parameters give more than 10 times or less than a tenth of the
weight from `species_info` at the median length of the species, or, for
species without parameters in `species_info`, when `a` (on the g and cm
scale) is outside 1e-4 to 1.

The weights in `Wgt` are returned in kg by default (`weight_unit`). With
swept area in \\km^2\\ from
[`add_swept_area()`](https://tokami.github.io/DATRASextra/reference/add_swept_area.md),
`HaulWgt / SweptArea` (see
[`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md))
is then the biomass in kg per \\km^2\\.

## See also

[`check_weights()`](https://tokami.github.io/DATRASextra/reference/check_weights.md),
[`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md)

## Examples

``` r

## Add numbers at length
dab <- add_numbers_at_length(dab)
#> Warning: Mixed accuracies found in var[[3]]$LngtCode - worst chosen: 1 cm
#> Warning: NAs found in var[[3]]$LngtCode - assumed to be 1 cm

## Fitted weight-at-length from CA data
x <- add_weight_at_length(dab, lw_source = "ca")

## Lookup weight-at-length from species_info
x <- add_weight_at_length(dab, lw_source = "lookup")

## Custom parameters (single species) - named vector
x <- add_weight_at_length(dab, lw_pars = c(a = 0.00832, b = 3.09))
#> Assuming that lw_pars are for weight in g and length in cm (set 'lw_unit' to change this).

## Custom parameters (single species) - data frame
x <- add_weight_at_length(dab, lw_pars = data.frame(a = 0.00832, b = 3.09))
#> Assuming that lw_pars are for weight in g and length in cm (set 'lw_unit' to change this).

## Custom parameters for weight in g and length in mm
x <- add_weight_at_length(dab, lw_pars = c(a = 0.00832 / 10^3.09, b = 3.09),
                          lw_unit = "g_mm")

## Weights in g instead of kg
x <- add_weight_at_length(dab, weight_unit = "g")

if (FALSE) { # \dontrun{
## Custom parameters for multiple species
pars <- data.frame(
  Valid_Aphia = c(127139L, 126436L),
  a = c(0.00832, 0.0045),
  b = c(3.09, 3.12)
)
x <- add_weight_at_length(x_multi, lw_pars = pars)
} # }
```
