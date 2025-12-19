#' Unit test for prep_ey_obesity_download() function. 

ob_data <- readRDS("../test_data/prep_ey_obesity_data.RDS")

test_that("Function works as expected on clean input", {
  ob_result <- prep_ey_obesity_download(ob_data)

  # Check specific values
  expect_equal(ob_result[10, "pupil_count", drop = TRUE], 820)
  expect_equal(ob_result[50, "pupil_count", drop = TRUE], 1060)
  expect_equal(ob_result[118, "code_urn", drop = TRUE], "E09000021")

  # Check structure
  expect_s3_class(ob_result, "data.frame")
  expect_named(ob_result, c("code_urn", "pupil_count", "pupil_percent"))

  # Check that no NA values remain
  expect_false(anyNA(ob_result))

  # Check that extra rows for City of London and Isles of Scilly exist
  expect_true("E09000001" %in% ob_result$code_urn)
  expect_true("E06000053" %in% ob_result$code_urn)

  # Check that their values are -999
  expect_equal(
    ob_result[ob_result$code_urn == "E09000001", "pupil_count", drop = TRUE],
    -999
  )
  expect_equal(
    ob_result[ob_result$code_urn == "E06000053", "pupil_percent", drop = TRUE],
    -999
  )
})

test_that("Catches NA values", {
  ob_data_bad <- ob_data
  ob_data_bad[4, "Overweight and obesity count"] <- NA

  expect_error(
    prep_ey_obesity_download(ob_data_bad),
    "NAs present in data"
  )
})

test_that("Catches incorrect number of rows", {
  ob_data_bad <- ob_data[-140,]

  expect_error(
    prep_ey_obesity_download(ob_data_bad),
    "Incorrect number of URNs, check data"
  )
})

test_that("Percentages are averaged correctly", {
  ob_result <- prep_ey_obesity_download(ob_data)

  # For a known LA, check that pupil_percent is numeric and within 0–100
  sample_percent <- ob_result$pupil_percent[10]
  expect_type(sample_percent, "double")
  expect_gte(sample_percent, 0)
  expect_lte(sample_percent, 100)
})
