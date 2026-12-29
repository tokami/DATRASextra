# DATRASextra (development version)

## Breaking changes

* `add_swept_area(method = "simple")` assumes a tow of 7.5 min for hauls without oxygen (`HaulVal == "N"`, BITS only), with the new argument `no_oxygen_dur`. These hauls are recorded with a duration of 0 min or of a standard tow, depending on the country. With a swept area of 0, their catch rate was not finite, and `calc_stratified_index()` dropped them, although their zero catch is real. `HaulDur` is not changed. `no_oxygen_dur = NULL` restores the old behaviour.

* `calc_stratified_index()` gives other standard errors and confidence intervals; `index` is unchanged. Strata with a single haul now get the pooled within-stratum variance of the other strata, instead of adding nothing to the variance, which made `se` too small. The confidence intervals use Satterthwaite's approximation of the degrees of freedom, instead of the number of strata minus one.

* `calc_stratified_index(cpue_method = "per_hour")` assumes a tow of 7.5 min for hauls without oxygen (`HaulVal == "N"`), as `add_swept_area()`, with the new argument `no_oxygen_dur`. Those with a recorded duration of 0 were dropped before.

* `add_total_weight_by_haul(per_minute = TRUE)` also assumes a tow of 7.5 min for hauls without oxygen, with the new argument `no_oxygen_dur`. `HaulWgtPerMin` was `NaN` for those with a recorded duration of 0, and is now 0.

* The argument `impute_missing` of `add_swept_area()` is deprecated. It never had an effect: missing values are always imputed with `method = "simple"`.

## New features

* `calc_stratified_index()` warns when the strata sampled differ between years, and gains `common_strata` to use only the strata sampled in every year (default `FALSE`).

## Bug fixes

* `as_fishglob()` silently dropped the catches of taxa with incomplete taxonomy, such as those identified to family only (e.g. Ammodytidae, Gobiidae), which have no genus. They are now kept.

* `clean_fishglob()` turned BITS hauls with a missing `BySpecRecCode` into rows of `NA`. They are now removed, as in the FishGlob code.

* `add_total_weight_by_haul_fishglob()` failed with "object 'aFG' not found" when `HL` already held the columns of `species_info`, e.g. after `add_species_info()`.

* `add_swept_area()` warns when hauls have a swept area of 0.

* `add_swept_area(method = "fishglob")` failed with unclear errors when no survey in the data has a FishGlob spread model (e.g. BTS alone), which now gives an informative error, and when no haul has a `GroundSpeed`, where missing distances now stay missing. The documentation now states that recorded spreads are always kept, as in the FishGlob code, also those that its corrections regard as implausible.

* `add_swept_area(method = "simple")` now doubles the swept area of double beam trawls (beam trawl gear codes with `GearEx == "DB"`), where the catches of two beam trawls are added. This was documented, but had no effect, so `SweptArea` and `SweptArea_median` of these hauls were half of what they should be, and densities per swept area twice as high. This affects mainly Dutch hauls with BT8 in BTS and BT12 in NL-BSAS. `WingSpread` still holds the width of a single beam. `method = "fishglob"` now doubles these hauls as well, but only gives a swept area for beam trawls with a recorded `WingSpread`, which is now stated in the documentation.

* `calc_stratified_index()` with `cpue_method = "per_swept_area"` gave indices 1e6 times too high: it still converted `SweptArea` from m^2, although `add_swept_area()` returns km^2. `index`, `se` and the confidence limits are now per km^2, as documented; `cv` and relative trends are unchanged. The same conversion was removed from `calc_spatial_indicators()`, where it cancelled out in the centre of gravity.

* `add_swept_area(method = "simple")` failed with "no rows to aggregate" when a distance was missing and no haul had a `GroundSpeed`, and left the swept area missing for gears without any recorded `GroundSpeed`, such as BT8 in BTS. The distance is now reconstructed with the median speed implied by the distance and duration of the other hauls of the gear. These hauls are flagged in `SweptArea_imputed`.

# DATRASextra 0.6.4

## Breaking changes

* `add_weight_at_length()` and `add_total_weight_by_haul()` now return the weights (`Wgt`, `HaulWgt`, `HaulWgtPerMin`) in kg instead of g, so that `HaulWgt / SweptArea` is the biomass in kg/km^2 (#51). The new argument `weight_unit = "g"` restores the old behaviour. The unit is stored in `attr(x, "weight_unit")`, kept by `c()`, printed with the object and used in the axis label of `plot_length_distribution()`. Changing the unit converts all weight columns in `HH` (`Wgt`, `HaulWgt`, `HaulWgtPerMin`), and `c()` converts the inputs to the unit of the first. Weight columns without the attribute, as in objects saved with earlier versions, are taken to be in g, with a message.

* `add_total_weight_by_haul()` warns when it reuses an existing `Wgt` and arguments for the length-weight relationship (`lw_pars`, `lw_source`, ...) are given, since they have no effect.

## New features

* `add_weight_at_length()` and `add_total_weight_by_haul()` gain `lw_unit` for the units of custom `lw_pars`: `"g_cm"` (weight in g, length in cm; assumed by default, with a message), `"kg_cm"` or `"g_mm"`. Since a mix-up of these units changes the weights about 1000-fold, a warning is given when custom parameters give more than 10 times or less than a tenth of the weight from `species_info` at the median length of the species (for species without parameters in `species_info`: `a` outside 1e-4 to 1 on the g and cm scale). The documentation and the article on biomass per unit effort now state the units: lengths in cm, DATRAS weights and the parameters from `CA` and `species_info` for weight in g and length in cm, swept area in km^2 (#51).

* New `get_statrec()` returns the ICES statistical rectangle of positions, and `get_statrec_coords()` the midpoint or corner of rectangles, following the ICES definition (rows `01`-`99` from 36 N, columns `A0`-`A3` and `B0`-`M8`, no letter `I`). `get_statrec()` reproduces all 6,758 rectangles of the ICES rectangle shapefile. `plot_datras_overview(spatial_basis = "statrec")` now uses `get_statrec_coords()` instead of `DATRAS::icesSquare2coord()`.

* `add_ices_areas()` assigns areas by position (new argument `by = "position"`, the default). Most rectangles lie in one area, and positions in the 506 rectangles that cross an area boundary (e.g. between the Skagerrak, the Kattegat and the North Sea) are assigned by point in polygon, from the area boundaries within these rectangles. No spatial packages are needed. On 100,000 random positions in the ICES area and the 23,515 cells of a North Sea prediction grid, the areas agreed with a point-in-polygon query on the full ICES area shapefile for every position in an area. `by = "statrec"` assigns the area of the rectangle, as before.

  `add_ices_areas()` also works on data frames, such as prediction grids, and on data without a `StatRec` column, such as surveys from other sources; `vars = "StatRec"` adds the rectangle of the position.

* New `drop_sparse_levels()` removes the hauls of levels of categorical variables, such as gears or ships, with fewer than `min_positive` positive hauls, whose effects in a model of catch rates are not estimable. The checks are repeated until nothing changes, since removing a ship lowers the counts of its gear. The removed levels are returned in the attribute `"dropped"`.

* New `add_grid_occupancy()` flags the prediction grid nodes where a species occurs: `occupied_years`, the number of years with a positive haul within `max_dist`, and `occupied`, whether this is at least `min_years` and the node lies within the depth range of the positive hauls. Restricting the prediction to these nodes avoids predictions far from any catch, which are near zero but very uncertain, and patches around single positive hauls.

* New `get_grid_distance()` returns the distance from each haul to the nearest grid node, e.g. to fit a model only to the hauls near the area of prediction.

* `add_grid_support()` gains `by`, to compute the columns separately for groups of hauls such as quarters (e.g. `coverage_1`, `coverage_3`); `depth` and `depth_probs`, to add `in_depth_range`, whether a node lies within the depth range of the hauls, which `supported` then also requires; and `min_coverage`, so that `supported` requires `coverage >= min_coverage`. On the 23,515 nodes of a North Sea grid, `by = Quarter` with these arguments gave the same columns as running the function per quarter and combining them by hand. Without the new arguments the result is unchanged.

* `add_grid_support()` gains `depth_tol` and `min_hauls` for local depth support: a node is only `supported` when at least `min_hauls` hauls within `max_dist` were taken at a depth within a factor of `1 + depth_tol` of the depth of the node (new columns `local_depth_hauls` and `local_depth_ok`). The overall depth range of the hauls (`depth`) does not catch nodes on a narrow slope next to a deep trench that is only fished in the trench, where a model with a depth effect predicts from hauls elsewhere at that depth. On the 5 km grid of the Skagerrak and Kattegat, `depth_tol = 0.35` and `min_hauls = 3` removed 304 of 1,872 supported nodes in quarter 1, mostly along the Norwegian coast.

* `add_bathymetry()` gains `clamp`, which sets depths outside `depth_range` to its nearest limit, so that a model of depth is not extrapolated.

* New `plot_grid()` maps columns of a prediction grid, one panel each: numeric columns in classes of a continuous palette (optionally transformed), logical, character and factor columns as categories. It adds land from `get_land()`, transformed to the coordinates of the grid (by default EPSG:3035 in km, as from `add_xy()`), hauls, and the boundaries of ICES areas, drawn along the cell edges where a column such as `Area_27` changes, so no area shapefile is needed.

* New `get_haul_catch()` returns the numbers or weight per haul from `add_total_numbers_by_haul()` or `add_total_weight_by_haul()`, summed over all or selected length classes, e.g. the response of a model of catch rates.

* New `summarise_catch()` summarises the hauls by groups such as year, survey or quarter: hauls, positive hauls, their percentage and the mean catch (per unit of effort with `offset`: the nominal catch rate), for each length class and all together.

* New `as_surveyindex()` prepares a `datras_raw` object for `surveyIndex::getSurveyIdx()`: the response matrix `Nage` (total, selected length classes, or one column per length class), `ctime`, and factors without unused levels.

* New `as_index_table()` turns an index from `surveyIndex::getSurveyIdx()` or `calc_stratified_index()` into a table with the standard deviation of the log index and the time of the survey, as used by surplus production models such as SPiCT.

## Bug fixes

* The `BySpecRecCode` labels printed by `clean_datras(verbose = TRUE, explain_codes = TRUE)` now match the ICES vocabulary `TS_BySpecRecCode`. Codes 2, 3, 5 and 6 had wrong labels (e.g. code 6, used by DYFS, is an open-ended fish species list, not a selected subset), and code 7, which is not in the vocabulary, was removed.

* The bundled reference tables (`species_info`, `survey_info`, `survey_info_full_raw`) were looked up from the package code by name, which finds the lazy-loaded data only when the package is attached. Without `library(DATRASextra)`, e.g. `DATRASextra::list_surveys()`, `add_species_info()`, the lookup of length-weight parameters and the new check of custom `lw_pars` failed with "object not found". A modified copy of a table in the global environment is still used first.

* Indexing a `datras_raw` object with repeated hauls (e.g. `x[c(1, 1, 2:n)]` for bootstrap resampling) dropped the class, the names of the tables and all attributes, including `cm.breaks` and `weight_unit`. They are now kept.

* `as_index_table()` kept only `Year` of a stratified index made with several `by` columns, so that the rows of e.g. two quarters of a year could not be told apart. The other `by` columns are now kept, and with a column `Quarter` the time is taken from the quarter of each row (with a warning if `quarter` or `time_of_year` give one time for several quarters).

* `add_grid_support()` and `add_grid_occupancy()` with `depth` gave `NA` instead of `FALSE` in `in_depth_range`, `supported` and `occupied` when none of the hauls (of a group of `by`) had a depth, so that `grid[grid$supported, ]` returned rows of `NA`. The range is then unknown, and the columns are `FALSE` with a warning.

* `download_datras()` handles the changes of the DATRAS Download API at the end of 2026 (#53). HL now gives the species as `AphiaID` instead of `ValidAphiaID`, so `Valid_Aphia` was missing from HL and `clean_datras()` failed. `Survey` now holds the ICES survey code (e.g. `B3499`), with the survey name moved to `DATRASSurvey`, so `Survey` and `haul.id` held codes instead of names. The scientific name in HL comes as `Species` instead of `ScientificName_WoRMS`. Both the old and the new field names are read. The new `AphiaID` is the accepted AphiaID, like `ValidAphiaID` before. `read_datras()` warns about archives downloaded with earlier versions after the change; download these again with `download_datras(..., overwrite = TRUE)`.

* The rectangle to area lookup of `add_ices_areas()` took the area at the centre of each rectangle, so that rectangles with their centre on land had no area (e.g. 45F7 in the Skagerrak and 41G0 in the Kattegat; 1,201 of 6,758 rectangles, against 587 now) and rectangles split between areas could get the smaller one (41G2 was 3.b.23, though 84 % of its sea is in 3.a.21). The lookup now takes the area with the largest share of the sea in the rectangle. It also covers rectangles missing from the ICES rectangle shapefile that hold sea, such as the Limfjord. `data-raw/make_ices_area_lookup.R` loaded the old `R/sysdata.rda` after building the new lookup, which overwrote it, so rebuilds did not take effect.


# DATRASextra 0.6.0

## New features

* `download_datras()` downloads from the ICES DATRAS Download API by default, the service behind `icesDatras::getDatrasUnaggregated()`. It fetches several years and all quarters in one request per record type and receives a zipped CSV file, where the DATRAS web service needs one XML request per record type, year and quarter plus availability checks for each year. Downloading and reading EVHOE 2015-2022 took 28 seconds, against 94 seconds through the web service.

  The archive is the same as before: one `<survey>_<year>.zip` exchange file per year, with the same columns, entries in `DATRAS_manifest.csv` (with `source = "download_api"`) and the same haul identifiers. The new field names of the API are mapped back to the exchange names. Read back with `read_datras()`, EVHOE 2015-2022 and BTS 2022 gave the same records from both routes.

  The new `method` argument chooses the route: `"api"` (default), `"webservice"` for the previous `DATRAS::getDatrasExchange()` route, or `"php"` for `DATRAS::downloadExchange()`. `use_php = TRUE` still works and is the same as `method = "php"`. The new `years_per_request` argument (default 10) limits how many years are fetched in one request, to bound memory for large surveys.

  The API files are read by DATRASextra itself rather than through `icesDatras::getDatrasUnaggregated()`, which currently changes some values while parsing. It truncates HL numbers at length to integers (ices-tools-prod/icesDatras#65) and reads ICES rectangles such as `"13E1"` as numbers when all rectangles of a file have that form. DATRASextra reads every column as text. It also corrects for HH files whose header lists two fields (`EDOM`, `ReasonHaulDisruption`) that the rows do not contain, which would otherwise move `DateofCalculation` into the wrong column (ices-tools-prod/icesDatras#63).

* Survey-year-quarters that have hauls but no length data (`HL`) at all are now reported. Their hauls would otherwise be treated as empty hauls with zero catch, while their length data are missing. DATRAS holds a few such cases, for example test entries (ices-tools-prod/icesDatras#59; NS-IDPS 2012 quarter 1 has a single test haul).

  `download_datras()` lists them in a warning and still writes the files as delivered. `clean_datras()` lists them in a message, and removes them with their `CA` records when the new argument `drop_without_hl = TRUE` is set (default `FALSE`). The check runs before `clean_datras()` filters species, and needs the complete `HL` table: it is skipped when there is no `HL` table, and data whose `HL` was subset to some species beforehand cannot be checked reliably.

* `as_table()` exports the length and individual data as well as the hauls, with the new argument `table`:
  - `table = "HL"` gives the raised numbers at length (`Count`) by haul, species and length class, summed over sex and catch category. By default (`zeros = TRUE`) it adds a row with `Count = 0` for every haul and species without a record, so that averages over hauls include the hauls where a species was not caught. `hl_by` changes the grouping, e.g. to keep sexes apart, and `type = "wide"` gives one row per haul and species with one column per length class.
  - `table = "CA"` gives one row per individual record. Records not matched to a haul are kept and reported instead of being dropped.

  Both carry the haul variables selected with `vars`, `add_vars` and `remove_vars`. Columns present in both tables are taken once, from `HH`. `table = "HH"`, the default, is unchanged. The numbers in `table = "HL"` are not rounded, whereas `add_numbers_at_length()` rounds each length class to whole fish, so their sum over a haul can differ slightly from `HaulN`.

* New `as_tibble()` method for `datras_raw` objects, so that `tibble::as_tibble(x)` and `x |> as_tibble()` return the table of `as_table()` as a tibble. It takes the same arguments as `as_table()`, including `table`. The method is registered only when tibble is installed, which is not required.

* `make_survey_grid()` gains `fill_gaps`, which closes holes and bays in the grid footprint narrower than about `2 * fill_gaps`, while the outer edge stays at `max_dist` from the outermost hauls. With `max_dist` alone, hauls farther apart than `2 * max_dist` leave holes inside the survey area. The grid is unchanged when `fill_gaps` is not used.

  This and the following four functions come from the FishMap project, where the same steps were repeated in several scripts. Rebuilt with them, the prediction grid of the FishMap cod model (quarters 1, 3 and 4) kept all but 4 of the 20,483 nodes of the original, which was built with polygon buffers, and added 0.7-1 %; the per-year support agreed for 99.4-99.6 % of the nodes.

* New `add_grid_support()` flags where the survey sampled each year. It adds `supported`, whether the hauls of a year and its neighbouring years cover a grid node, and `coverage`, the share of years in which a node is covered. Predictions in unsupported nodes are extrapolations.

* New `add_bathymetry()` adds the depth from NOAA's ETOPO bathymetry, via the `marmap` package, to a grid or to `HH`. The download can be kept and reused, and `depth_range` flags positions within the depths the survey fishes.

* New `add_xy()` adds projected coordinates (by default EPSG:3035 in km) to `HH` or a data frame, and with `inverse = TRUE` longitude and latitude to a projected grid.

* New `suggest_length_cuts()` derives length groups with about equal numbers of fish, for `length_cuts` in `add_total_numbers_by_haul()`, with the realised share of fish and a label for each group.

* The article on building a spatiotemporal prediction grid covers projected coordinates, gap filling, support per year and depth.

* The package is much smaller: the source package went from 11.6 MB to 3.4 MB, below the 5 MB that CRAN expects. The gear spread models used by `add_swept_area(method = "fishglob")` no longer carry the residuals, fitted values and model frames of the hauls they were fitted to. This takes them from 59 MB in memory, loaded with the package every time, to 0.3 MB; their predictions are unchanged. The example data are compressed with xz.

  "Data processing and quality control" is now an article on the package website (https://tokami.github.io/DATRASextra/articles/data-processing-and-qc.html) instead of a vignette, so it is no longer available with `vignette()`. The maps in the tutorial vignette are lighter, using `plot_datras_overview()`.

## Breaking changes

* `read_datras()` now defaults to `min_file_size = 0`, so only empty files are skipped; it was `1e4` bytes. Small archives, such as a survey year with few hauls or a subset written with `write_datras()`, were dropped without being read. Files that cannot be read are now skipped with the reason (see Bug fixes), so the size filter is no longer needed to protect the read. Skipped files are reported with `message()`, which `verbose = FALSE` silences.

* The two example data sets `mini` and `mini_fishglob` are merged into one, `mini`, which now holds the former `mini_fishglob`: the same four surveys (NS-IBTS, BITS, BTS, EVHOE) and five species as before, but for 2015-2020 and all quarters instead of 2022-2023 (13,080 hauls instead of 3,939). These years overlap with the public FishGlob data, which the FishGlob article needs. `mini_fishglob` is removed; use `mini` instead. Code that relied on the years 2022-2023 in `mini` needs to use 2015-2020.

* `read_datras()` returns empty fields in exchange files as `NA` instead of an empty string or an empty factor level (`""`). Archives written by the web service route store missing values as empty fields, so these columns now read the same as from files that use the `-9` code. `haul.id` is not changed, so a haul without a station number keeps an identifier such as `"BTS:2022:1:GB:74E9:BT4P::5"`. Code that tests for `""` should test with `is.na()` instead.

## Bug fixes

* `add_weight_at_length()` and `add_total_weight_by_haul()` weighed each length class at the mid length of the next larger class, e.g. 8.5 cm instead of 7.5 cm for the class `[7,8)`. `Wgt` and `HaulWgt` were therefore too high, by about 46% at 7.5 cm and 12% at 25 cm for 1 cm classes and `b = 3`, for every `lw_source` and for custom `lw_pars`. Weights are now lower than with earlier versions. With `lw_source = "lookup"`, `plus_group` is now also applied, and an `Inf` upper limit no longer gives an infinite weight for the last class.

* With `lw_source = "ca"`, `add_weight_at_length()` and `add_total_weight_by_haul()` fitted the length-weight model to the recorded `CA` lengths, which are the lower limits of the measuring classes, but predicted weights at the mid lengths of the length bins. This gave weights that were too high, by about 20% at 7.5 cm and 6% at 25 cm for 1 cm classes and `b = 3`. The model is now fitted to the mid lengths of the measuring classes, i.e. `LngtCm` plus half the class width given by `LngtCode` (1 cm is assumed when `LngtCode` is missing). `check_weights()` fits and plots the same way, so its estimate of `a` changes.

* `read_datras()` no longer drops a whole exchange file because of an exact duplicate HH record. Such duplicates (e.g. in NS-IBTS 1991 as served by ICES) made `DATRAS::readICES()` stop with "Duplicated rows found in HH data", so the year was skipped with only "Error with: <file>". Identical HH lines are now removed before reading and reported. When a file still cannot be read, the message gives the reason.

  All inputs (a folder with or without `surveys`/`years`, or zip files) now go through the same reader, so `recursive`, `min_file_size` and the duplicated haul id check apply to all of them, and one unreadable file no longer stops the others from being read.

* `read_datras()` failed with "must have 'max' > 'min'" when every zip file was smaller than `min_file_size`. It now stops with an error that names the cause.

* `write_datras()` reported "Created zip file" even when no file was written. `utils::zip()` calls an external `zip` program, which is often missing on Windows unless Rtools is installed, and then fails with only a warning. The zip archive is now written with the `zip` package, which needs no external program, and `write_datras()` stops with an error if the file does not exist afterwards. This made `download_datras()` fail on such machines with errors that did not point to the cause. `zip` is a new dependency.

## Documentation

* `citation("DATRASextra")` now gives the published article: Mildenberger, T. K., Maioli, F., & Berg, C. W. (2026). DATRASextra: An R package for streamlined workflows with ICES DATRAS bottom-trawl survey data. SoftwareX, 36, 103108. <https://doi.org/10.1016/j.softx.2026.103108>.

* The download route through the ICES DATRAS Download API now credits the *icesDatras* package, whose approach it follows, in the README, the package description and the code. *icesDatras* is added to `Suggests`.


# DATRASextra 0.5.0

## New features

* Data extracted from ICES DATRAS now carries a record of where it came from, retrievable with the new `extraction()` function. The record has one row per survey, year and quarter and reports the ICES calculation date, the extraction date, the source and endpoint, the archive file and its checksum, and the versions of DATRASextra, DATRAS, icesDatras and R that produced the object. It follows the data through the processing pipeline and is reconciled with the records still present, so subsetting narrows it instead of leaving stale entries behind.

  The central field is `DateofCalculation`, supplied by ICES, which records when a block of records was last recalculated. Because ICES revises historical data as well as appending to it, this is the only reliable way to tell that an analysis will no longer reproduce against the current database. It is reconstructed from the data themselves when no explicit record is available, so `extraction()` also works on archives and objects created before this release.

* New `write_manifest()`, `read_manifest()` and `verify_extraction()` describe and check a local archive. `write_manifest()` records a checksum and the ICES calculation date for every survey-year-quarter in a directory of exchange files, and `verify_extraction()` re-reads the archive and reports each entry as `ok`, `changed` (contents differ locally), `revised` (ICES recalculated the data upstream), `missing` or `new`. Two users can compare manifests to confirm they hold identical data without hosting anything.

  `download_datras()` maintains the manifest automatically, and it can be built for any directory of exchange files regardless of how it was produced.

* `write_datras()` now returns the path with `payload_hash`, `zip_hash` and `algo` attributes. The payload hash is taken over the exchange file inside the archive, so it is identical whenever the data are identical; the archive hash is not, because `utils::zip()` stores the modification time of the file it compresses.

* New `reference_tables()` reports the lookup tables bundled with the package
  - `species_info`, `survey_info`, `survey_info_full_raw`, `spawning_info` and the internal ICES area and gear-spread tables - together with when each was generated, which script generated it, what it was generated from, and a hash that shows whether it still matches the version recorded in the package registry (`inst/reference_tables.dcf`). These tables are snapshots of external sources such as WoRMS and the ICES web services, so an analysis can depend on how old they are; this makes that visible. Maintainers regenerate the registry with `DATRASextra:::.write_reference_registry()` after rebuilding any table in `data-raw/`, and a test fails if the two drift apart.

* The vignette `vignette("data-processing-and-qc")` gains a section on recording and verifying an extraction, and on the age of the bundled reference tables.

* New vignette `vignette("data-processing-and-qc")` documenting every processing and quality-control step from download to analysis-ready object. It covers what `DATRAS::getDatrasExchange()` and `DATRAS::readICES()` do before any DATRASextra function is called (column renaming, the `-9` missing value sentinel, matching of orphan `CA` records, and the derived `haul.id`, `LngtCm`, `Species` and `Count` columns), enumerates the filters applied by `clean_datras()` and how to change or replace them, documents the rule-based and percentile checks of `check_outliers()` together with the diagnostic attributes it attaches, and lists further checks left to the user.

* `read_datras()` gains a `strict` argument, passed through to the underlying DATRAS reader. It controls how `CA` records without a haul identifier are matched back to a haul: the default `strict = TRUE` leaves records with several candidate hauls unmatched, while `strict = FALSE` assigns records with several candidate hauls to one of them at random. This changes the default behaviour of `read_datras()`. `download_datras()` takes the same argument and passes it on when `return_data = TRUE`; it has no effect on the files written to disk, which hold the exchange data as delivered by ICES.

* `plot_datras_overview()` gains `subset`, a filter applied to the haul table before anything is plotted. It takes an unquoted expression evaluated within the data, as in `subset()`, for example `plot_datras_overview(subset = Survey %in% c("DYFS", "SNS"), by_survey = TRUE)` to plot two surveys from the bundled overview instead of all of them. A character string or a logical vector are also accepted for filters built programmatically.

## Bug fixes

* `reference_tables()` reported every bundled table as `"unregistered"` on R older than 4.6.0. `read.dcf()` only learned to skip `#` comment lines in R 4.6.0, so the comment header of `inst/reference_tables.dcf` made the parser fail and the registry read back empty. The header is now stripped before parsing.

* `plot_datras_overview(years = ...)` matched nothing when `Year` was stored as a character string, which is the case for the bundled `survey_info_full_raw` used when `x = NULL`. Years are now compared as character, so numeric `years` work for both character and integer columns.

* `reference_tables()` reported every bundled table as `"changed"` whenever it ran under an R version other than the one that wrote the registry. The hashes covered the serialisation header, which records the R version that produced the stream, so they changed on every R release even though the tables had not. The header is now excluded, and the registry has been regenerated; the hashes in it therefore differ from those shipped in earlier versions. `.hash_object()` also works again on R older than 4.5.0, where `tools::md5sum()` has no `bytes` argument.

* `download_datras()` returned data for the wrong years when several surveys were downloaded in one call without specifying `years`. The per-survey year list overwrote the `years` argument inside the download loop, so the archive was read back filtered to the year coverage of whichever survey came last: `download_datras(surveys = c("NS-IBTS", "BITS"))` returned no NS-IBTS data from before the first BITS year. Only the returned object was affected; the files written to disk were always complete, and re-reading such an archive with `read_datras()` gives the full data.

* `download_datras()` failed for every survey and year with `Error in Year + (Month - 1) * 1/12 : non-numeric argument to binary operator`. The ICES DATRAS field list declares `Year` and `TimeShot` as character fields, and icesDatras 1.5.2 (released 2026-06-25) started applying that schema to downloaded data by default, so the arithmetic in `DATRAS:::addExtraVariables()` was handed character vectors. Reading archived exchange files was never affected, because those are parsed from CSV. The fix is in DATRAS, which now coerces the fields that must be numeric, so DATRASextra requires DATRAS >= 1.01.2. Users on an older DATRAS can work around it with `options(icesDatras.fix_types = FALSE)`.

* `check_outliers(action = "remove")` discarded every attribute of the object it returned, because the removal step rebuilt the object with `lapply()` and restored only the class. Objects lost `cm.breaks`, `swept_area_summary` and `swept_area_unit`, so a subsequent call to a function depending on them failed with a message about a missing spectrum. Attributes are now preserved.

* `c()` on two `datras_raw` objects discarded the attributes of both. This was invisible before extraction records existed, but it is the point at which survey-year files read separately are combined, so it now merges their records instead.

* `clean_datras(impute_missing_depth = TRUE)` failed for every input with `invalid type (list) for variable 'mgcv::s(lon, lat, k = 200)'`. `mgcv` identifies smooth terms by matching the bare symbol `s`, so the namespace-qualified call in the model formula was never recognised as a smooth. The formula is now built in an environment that provides `s`, and the basis dimension is capped at the number of unique haul positions so that imputation also works for small objects.

## Minor changes

* `prune_datras()` now retains `DateofCalculation` in `HH`. It was previously dropped, which removed the only indication of when ICES last recalculated the records. This adds one integer column per haul.

* The default discrete colour palette used by the plotting functions is now sampled at equally spaced CIE L* lightness along the package colour ramp instead of taking the first `n` anchor colours. Previously two or three groups were assigned neighbouring colours from the light end of the ramp (sand, algae green, sea green), which separated poorly on screen and in print, and were close to indistinguishable under red-green colour vision deficiency. The new selection spans the full ramp, keeps the light-to-dark ordering, and increases the smallest pairwise colour distance for two groups by roughly a factor of four. Plots that rely on the default palette will change appearance; passing `col` explicitly reproduces any previous colours.

* Plots with a single group now use the teal anchor as the default colour rather than the palest anchor of the ramp, which had very little contrast against a white background. This affects `plot_stratified_index()`, `plot_spatial_indicators()` and `plot_length_distribution()`.

* `calc_stratified_index()` and `calc_spatial_indicators()` now return grouping columns with their natural type. `HH$Year` is stored as a factor, which was carried into the result tables, so `Year` came back as a factor or a character string. Columns whose values are all numeric are converted back to numeric; genuinely categorical groups such as `Survey` are unchanged.

* `plot_spatial_indicators()` draws connected lines and a continuous axis whenever the x variable is numeric-valued, including years stored as a factor or character. Previously such an x variable took the categorical branch, which drew unconnected points and one tick mark per level. Non-numeric x variables are still drawn as categories.

* `plot_stratified_index()` gains `y_scale`. By default (`"auto"`) the index is divided by a power of 1000 chosen from the data and the factor is stated in the y-axis label, for example `Index (per km^2) [10^9]`, so that wide tick labels no longer overlap the axis label. Use `y_scale = "none"` for the previous behaviour or pass an exponent directly. `ylim` is still given in the original units.


# DATRASextra 0.4.0

This release focuses on API consistency. Several arguments and function names have been renamed so that naming conventions are uniform across the package (e.g. `verbose` instead of `warn_missing`, `legend` instead of `do_legend`, `write_datras` instead of `write_exchange`). Two new arguments have been added: `plus_group` in `add_total_weight_by_haul()` and `lw_pars` in the weight functions for supplying custom length-weight parameters. The default bin width in `add_numbers_at_length()` now matches the survey's native recording resolution instead of always using 1 cm. All renaming changes are breaking; see the detailed entries below.

## Breaking changes (API consistency)

* `prune_datras()`: arguments `remove_hl` and `remove_ca` renamed to `drop_hl` and `drop_ca` to match the verb used by `drop_hl()` and `drop_ca()`. Argument `warn_missing` renamed to `verbose` for consistency with all other functions.

* `plot_length_distribution()` and `plot_species_composition()`: argument `do_legend` renamed to `legend` for consistency with `plot_datras_overview()`, `plot_stratified_index()`, and `plot_spatial_indicators()`. `legend_ncol` default changed from `1L` to `1`.

* `get_aphia()`: first argument renamed from `x` to `species`.

* `get_latin()`: first argument renamed from `x` to `aphia`.

* `write_exchange()` renamed to `write_datras()` for consistency with `read_datras()`.

* `add_swept_area_simple()` is no longer exported. Use `add_swept_area()` (with default `method = "simple"`) instead.

* `add_swept_area()` output column `SweptArea.median` renamed to `SweptArea_median`, for consistency with the underscore naming convention used elsewhere (e.g. `SweptArea_imputed`).

## Breaking changes

* `check_lengths()` and `check_weights()` now return the input `datras_raw` object invisibly (consistent with `check_outliers()`), instead of a plain list. Results are attached as attributes: `attr(x, "length_check")` and `attr(x, "weight_check")`, respectively. Code that assigned the return value to a separate variable (e.g. `res <- check_lengths(x)`) and then accessed `res$lPars` should be updated to `x <- check_lengths(x)` and `attr(x, "length_check")$lPars`.

* The default for `impute_missing_depth` in `clean_datras()` has changed from `TRUE` to `FALSE`. Enable explicitly with `impute_missing_depth = TRUE` if needed (requires the `mgcv` package).

## Minor changes

* `add_total_weight_by_haul()` gains a `plus_group` argument (default `FALSE`), passed through to `add_weight_at_length()`. Argument order changed: `per_minute` moved to the last position so shared filtering arguments (`max_length`, `max_weight`) align with `add_weight_at_length()`.

* `add_numbers_at_length()`: default for `by` changed from `1` to `get_accuracy_cm(x)`, consistent with `check_lengths()` and `add_total_numbers_by_haul()`. Surveys recorded at 0.5 cm resolution now use 0.5 cm bins by default.

* `add_weight_at_length()` and `add_total_weight_by_haul()` gain a `lw_pars` argument for supplying custom length-weight parameters `a` and `b` directly, without modifying the internal `species_info` table. Accepts a named vector (`c(a = 0.01, b = 3.0)`), a named list, or a data frame with columns `a` and `b`. For multi-species objects, a data frame with a `Valid_Aphia` (or `aphia`) column can be used to supply per-species parameters; species not covered fall back to `lw_source`.

* `mgcv` and `icesDatras` are no longer hard dependencies. Both have been removed from `Imports`; `mgcv` is now listed under `Suggests`. The DATRAS API calls previously handled by `icesDatras` are now made directly in base R.

* `add_swept_area()` (simple method) now reports swept-area missingness and imputation. It adds a per-haul logical column `SweptArea_imputed` to `HH`, attaches a survey-by-gear summary as `attr(x, "swept_area_summary")`, and prints it unless `verbose = FALSE`. The summary reports `n_imputed` / `prop_imputed` and `n_NA` / `prop_NA`, the hauls whose swept area is still `NA` after imputation (e.g. gears that cannot be imputed). A new `full_report` argument (default `FALSE`) additionally reports per-column missingness counts (`na_DoorSpread`, `na_WingSpread`, `na_Distance`, `na_HaulDur`) of the original input columns.

* Added the article *Matching EMODnet seabed habitats to hauls*, showing how to download EUSeaMap polygons from the EMODnet Seabed Habitats WFS and attach a seabed habitat class to each haul in `HH` with a spatial join.

* Replaced the article *Constructing a prediction grid within a survey domain* with *Building a spatiotemporal prediction grid*, which uses the new `make_survey_grid()` function to build the grid and add a year dimension.



# DATRASextra 0.1.1

## New features

* New `make_survey_grid()` function creates a regular prediction grid from coordinate vectors. Supports any coordinate system, optional pruning of grid nodes by maximum distance to observations (via `RANN`), and optional crossing with a time vector.

* New `spawning_info` dataset: a lookup table of spawning months by species and ICES area, including the WoRMS AphiaID for each species.

* `read_datras()` gains a `ncores` argument (default `1`) for parallel reading of zip files using `parallel::mclapply()`. Effective on non-Windows systems; falls back silently to sequential on Windows.

## Minor changes

* Added vignette *Working with datras_raw objects* introducing the `datras_raw` / `DATRASraw` class structure and common workflows.

* Added the *Getting started* article *The datras_raw object*, describing the object structure, indexing, ICES vocabulary lookups, and the numbers- and weight-at-length matrices.

* `download_datras()` gains a `timeout` argument (default `10` seconds). When the ICES DATRAS server does not respond within the given time (e.g. due to firewall restrictions), the function now falls back to cached survey/year information instead of hanging indefinitely. The timeout also applies to the internal survey-list lookup.

## Bug fixes

* Fixed `$` and `$<-` dispatch on `datras_raw` objects (#38). The `DATRAS` package defines `$.DATRASraw` to look inside `x[[2]]`, which was written for an older internal structure and caused `x$HH` to return `NULL` instead of the HH data frame. New `$.datras_raw` and `$<-.datras_raw` methods intercept dispatch before the broken method is reached: if the name matches a top-level table (`CA`, `HH`, or `HL`) the table is returned or replaced; otherwise the call is routed to the HH data frame, preserving the existing column-shortcut convention used internally (e.g. `x$SweptArea <- ...`).



# DATRASextra 0.1.0

## Initial beta release

This is the first beta release of `DATRASextra`, an R package extending the ICES DATRAS workflow with tools for downloading, processing, cleaning, standardising, and analysing bottom-trawl survey data.

### Main features

* Download and import ICES DATRAS survey data
* Read, write, clean, and subset `datras_raw` objects
* Reproduce key components of the FishGlob data-processing workflow
* Estimate swept area and standardise haul metrics
* Calculate numbers- and weight-at-length distributions
* Aggregate total numbers and biomass by haul and length group
* Support species harmonisation and WoRMS-based taxonomic information
* Visualise survey structure, catch composition, and length distributions
* Convert DATRAS data into FishGlob-like formats for downstream analyses

### Notes

* This is an early beta release and the API may still change.
* Additional documentation, vignettes, and workflow examples are under development.
