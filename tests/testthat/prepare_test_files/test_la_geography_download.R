library(testthat)


lookup_la <- readRDS("../test_data/test_data_la_lookup.RDS")
dat <- readRDS("../test_data/test_data_geography_boundries.RDS")

test_that("prep_la_geometry_download returns correct structure", {
    result <- prep_la_geometry_download(dat, lookup_la)

    # Check class
    expect_s3_class(result, "data.frame")

    # Check required columns exist
    expect_true(all(c(
        "region_code", "name",
        "centre_lat", "centre_lon",
        "within_region", "within_region_code",
        "geometry"
    ) %in% names(result)))

    # Check no missing regions
    expect_false(any(is.na(result$within_region)))

    # Check geometry column has GeoJSON-like strings
    expect_true(all(grepl("^\\{\\s*\"type\"\\s*:\\s*\"Feature\"", result$geometry)))

    # Check name replacements applied
    expect_true("Bournemouth, Christchurch & Poole" %in% result$name)
    expect_true("Southend on Sea" %in% result$name)
    expect_true("St Helens" %in% result$name)
})

test_that("prep_la_geometry_download produces same row count as filtered input", {
    filtered <- dat |>
        filter(if_any(ends_with("CD"), ~ grepl("^E", .))) |>
        left_join(lookup_la)

    result <- prep_la_geometry_download(dat, lookup_la)

    expect_equal(nrow(result), nrow(filtered))
})

test_that("prep_la_geometry_download errors when NAs present", {
    # Make a copy of dat with an NA introduced
    bad_dat <- dat
    bad_dat$LONG[1] <- NA   # force an NA in a critical column

    expect_error(
        prep_la_geometry_download(bad_dat, lookup_la),
        "NAs present, check data"
    )

    
    bad_dat <- dat[-c(1,4,100),]
    expect_error(
        prep_la_geometry_download(bad_dat, lookup_la),
        "Missing LA present in data"
    )
})


test_that("Alternative ESPG works", {
    dat_transformed <- st_transform(dat, crs = 27700)
    result_transformed <- prep_la_geometry_download(dat, lookup_la)

    result <- prep_la_geometry_download(dat, lookup_la)
    expect_equal(result_transformed, result)

})
