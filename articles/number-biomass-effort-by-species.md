# Extract abundance or biomass per unit effort for a single species

``` r


library(DATRASextra)

# select survey

survey <- "NS-IBTS"

# create temporary directory

tmp <- file.path(tempdir(), "DATRASextra")

dir.create(tmp, recursive = TRUE, showWarnings = FALSE)

# download data

download_datras(path = tmp, surveys = survey, years = 2021)

# read in
surv0 <- read_datras(file.path(tmp, survey))

# clean data
surv <- clean_datras(surv0)

# subset for your species
surv <- subset(surv, Valid_Aphia == "126822") # Horse mackerel
```

To calculate abundance or biomass per unit effort, the information in
the `HL` table first needs to be raised to the haul level. A convenient
first step is to add numbers-at-length:

``` r


surv <- add_numbers_at_length(surv)
```

This adds a matrix `N` to the `HH` table, containing the estimated
numbers in each length class for each haul. The length classes can be
modified with the `cm_breaks` or `by` arguments. The total abundance by
haul can then be obtained by summing over length classes:

``` r


surv <- add_total_numbers_by_haul(surv)
```

By default, this adds a single column `HaulN` to the `HH` table. More
generally, custom bins can be specified via `length_cuts`. In that case,
the result may contain separate totals for broader user-defined length
groups.

If species-specific length and weight information are available in `CA`,
or suitable length-weight relationships are available in the
`species_info` table, the numbers can also be converted to biomass:

``` r


surv <- add_total_weight_by_haul(surv)
```

This adds `HaulWgt` to the `HH` table, containing the total estimated
biomass by haul in kg. To standardize abundance and biomass by swept
area, a swept-area estimate can be added to each haul:

``` r


surv <- add_swept_area(surv)
```

This adds swept-area estimates to the `HH` table based on haul distance
and gear width information. When gear information is missing, values are
imputed automatically (see
[`?add_swept_area`](https://tokami.github.io/DATRASextra/reference/add_swept_area.md)).
Abundance per unit effort and biomass per unit effort can then be
calculated by dividing haul-level totals by swept area (in km²):

``` r


# abundance per km2 (numbers/km2)
surv[['HH']]$CPUE_N <- surv$HH$HaulN / surv$HH$SweptArea

# biomass per km2 (kg/km2)
surv[['HH']]$CPUE_W <- surv$HH$HaulWgt / surv$HH$SweptArea
```

The resulting variables contain standardized density estimates expressed
as:

- numbers per \\km^2\\ (`CPUE_N`)

- biomass in kg per \\km^2\\ (`CPUE_W`)

## Units

The units follow from the DATRAS data:

- Lengths are in cm: `LngtCm` is converted from the length class and the
  length code (`LngtCode`) of each record.
- Individual weights in `CA` (`IndWgt`) are in g, so the length-weight
  parameters fitted to `CA` (`lw_source = "ca"`) give the weight in g
  for the length in cm. The parameters in `species_info`
  (`lw_source = "lookup"`, from FishBase) are on the same scale.
- [`add_weight_at_length()`](https://tokami.github.io/DATRASextra/reference/add_weight_at_length.md)
  and
  [`add_total_weight_by_haul()`](https://tokami.github.io/DATRASextra/reference/add_total_weight_by_haul.md)
  return the weight in kg by default (`weight_unit = "g"` for g); the
  unit is stored in `attr(x, "weight_unit")`.
- Swept area from
  [`add_swept_area()`](https://tokami.github.io/DATRASextra/reference/add_swept_area.md)
  is in km² (wing spread and distance in m).

Hence `HaulWgt / SweptArea` is in kg/km². Custom length-weight
parameters (`lw_pars`) are assumed to be for weight in g and length in
cm; use `lw_unit` if they are for weight in kg (`"kg_cm"`) or length in
mm (`"g_mm"`).
