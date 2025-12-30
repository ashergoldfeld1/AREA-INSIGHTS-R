test_data <- readRDS("../test_data/test_prep_msoa_data.RDS")

boundary_data <- test_data[[1]]
lookup_msoa <- test_data[[2]]
lookup_la <- test_data[[3]]

tmp_geojson <- "../test_data/outfile.geojson"

test_that("prep_msoa_geometry returns correct structure and row count", {

  result <- prep_msoa_geometry(
    boundary_data,
    lookup_msoa,
    lookup_la,
    tmp_geojson
  )

  expect_equal(nrow(result), MSOA_COUNT)

  expect_true(all(c(
    "region_code", "name", "centre_lat", "centre_lon",
    "within_region", "within_region_code", "within_la_code", "geometry"
  ) %in% names(result)))

  expect_false(any(is.na(result)))
})


test_that("prep_msoa_geometry errors when MSOA_COUNT is incorrect", {

    boundary_data <- boundary_data[-10,]
    expect_error(
    prep_msoa_geometry(boundary_data, lookup_msoa, lookup_la, tmp_geojson),
    "some MSOA's missing"
    )
})

test_that("column renaming logic produces expected names", {

  result <- prep_msoa_geometry(
    boundary_data,
    lookup_msoa,
    lookup_la,
    geoJSON_path = tmp_geojson
  )

  expect_true("name" %in% names(result))
  expect_true("region_code" %in% names(result))
  expect_false("MSOA21NM" %in% names(result))
})

test_that("GeoJSON file contains expected number of features", {

    prep_msoa_geometry(
        boundary_data,
        lookup_msoa,
        lookup_la,
        geoJSON_path = tmp_geojson
    )

    json_lines <- readLines(tmp_geojson)

    # Count occurrences of "Feature"
    feature_count <- sum(grepl("\"type\": \"Feature\"", json_lines))

    expect_equal(feature_count, MSOA_COUNT)
})
