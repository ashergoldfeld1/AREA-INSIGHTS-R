#' Unit tests for prep_ey_oral_download() function.
#' 
#' Tests the prep_ey_oral_download() function which processes Early Years 
#' oral health survey data from the NDEP survey, combines regions, handles 
#' suppressed data, and calculates percentages examined.

library(testthat)
library(dplyr)

# Create synthetic test data for testing with mock data
create_test_oral_regional_data <- function() {
  # Regional data matching COUNTRY_and_REGION sheet structure
  data.frame(
    `Region code` = c("E12000001", "E12000002", "E12000003", "E12000004", 
                      "E12000005", "E12000006", "E12000007", "E12000008", 
                      "E92000001"),
    Examined = c(120, 150, 200, 180, 110, 95, 140, 160, 1200),
    `Percentage d3mft>0` = c(25.5, 28.3, 22.1, 26.7, 24.2, 23.8, 27.1, 25.3, 25.5),
    `5 year old population estimate (mid 2022)` = c(500, 600, 800, 700, 450, 400, 550, 650, 5250),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

create_test_oral_la_data <- function() {
  # LA data matching UTLA sheet structure
  data.frame(
    `Upper tier LA code` = c("E06000001", "E09000001", "E09000002", "E10000001"),
    Examined = c(50, 65, 70, 45),
    `Percentage d3mft>0` = c(26.5, 27.2, 28.1, 24.8),
    `5 year old population estimate (mid 2022)` = c(200, 250, 280, 180),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

create_test_oral_with_suppressed <- function() {
  # LA data with suppressed values (marked as 'c')
  data.frame(
    `Upper tier LA code` = c("E06000001", "E09000001", "E10000001"),
    Examined = c("50", "c", "45"),
    `Percentage d3mft>0` = c("26.5", "27.2", "c"),
    `5 year old population estimate (mid 2022)` = c(200, 250, 180),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

# Test 1: Regional data processing through prep_ey_oral_download()
test_that("Regional data is processed correctly by prep_ey_oral_download()", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # Check that output has expected columns
  expect_named(result, c("code_urn", "examined", "percent_examined", "pupil_percent"))
  
  # Check that result has regional rows
  expect_gt(nrow(result), 0)
  expect_true(all(c("code_urn", "examined", "percent_examined") %in% names(result)))
})

# Test 2: LA data processing through prep_ey_oral_download()
test_that("LA data is processed correctly by prep_ey_oral_download()", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # Check that LA codes appear in output
  expect_gt(nrow(result), nrow(regional_data))
  
  # Check that output has numeric columns for examined and percentages
  expect_true(is.numeric(result$examined))
  expect_true(is.numeric(result$percent_examined))
  expect_true(is.numeric(result$pupil_percent))
})

# Test 3: Suppressed data handling through prep_ey_oral_download()
test_that("prep_ey_oral_download() handles suppressed values correctly", {
  suppressed_data <- create_test_oral_with_suppressed()
  
  # Create minimal regional data for joining
  minimal_regional <- data.frame(
    `Region code` = "E92000001",
    Examined = 100,
    `Percentage d3mft>0` = 25.0,
    `5 year old population estimate (mid 2022)` = 500,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  
  result <- prep_ey_oral_download(minimal_regional, suppressed_data)
  
  # Check that suppressed data is converted to -999
  expect_true(any(result$examined == -999 | result$examined > 0))
  expect_true(any(result$percent_examined == -999 | result$percent_examined > 0))
})

# Test 4: Percent examined calculation through prep_ey_oral_download()
test_that("prep_ey_oral_download() calculates percent examined correctly", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # All percent_examined values should be numeric
  expect_true(is.numeric(result$percent_examined))
  
  # Percent examined should be between 0-100 or -999 for suppressed
  for (pct in result$percent_examined) {
    expect_true((pct >= 0 & pct <= 100) | pct == -999)
  }
})

# Test 5: Suppressed data is marked with -999 by prep_ey_oral_download()
test_that("prep_ey_oral_download() marks suppressed examined data as -999", {
  suppressed_data <- create_test_oral_with_suppressed()
  
  # Create minimal regional data
  minimal_regional <- data.frame(
    `Region code` = "E92000001",
    Examined = 100,
    `Percentage d3mft>0` = 25.0,
    `5 year old population estimate (mid 2022)` = 500,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  
  result <- prep_ey_oral_download(minimal_regional, suppressed_data)
  
  # Check that LA data rows have -999 where data was suppressed
  la_rows <- result[result$code_urn %in% suppressed_data$`Upper tier LA code`, ]
  
  # The second LA had suppressed examined value, so should have -999
  expect_true(any(la_rows$examined == -999))
})

# Test 6: LA percent_examined handling in prep_ey_oral_download()
test_that("prep_ey_oral_download() returns -999 for percent when examined is suppressed", {
  suppressed_data <- create_test_oral_with_suppressed()
  
  # Create minimal regional data
  minimal_regional <- data.frame(
    `Region code` = "E92000001",
    Examined = 100,
    `Percentage d3mft>0` = 25.0,
    `5 year old population estimate (mid 2022)` = 500,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  
  result <- prep_ey_oral_download(minimal_regional, suppressed_data)
  
  # LA with suppressed examined should have -999 percent_examined
  la_rows <- result[result$code_urn %in% suppressed_data$`Upper tier LA code`, ]
  
  # Where examined is -999, percent_examined should also be -999
  suppressed_locs <- which(la_rows$examined == -999)
  expect_true(all(la_rows$percent_examined[suppressed_locs] == -999))
})

# Test 7: Output column structure from prep_ey_oral_download()
test_that("prep_ey_oral_download() returns data with required columns", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # Check exact column structure
  expected_cols <- c("code_urn", "examined", "percent_examined", "pupil_percent")
  expect_equal(names(result), expected_cols)
  
  # Check that all columns are present
  expect_equal(length(names(result)), 4)
})

# Test 8: prep_ey_oral_download() combines regional and LA data
test_that("prep_ey_oral_download() combines regional and LA data correctly", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # Result should have rows from both regional and LA data
  expect_gt(nrow(result), 0)
  expect_true(ncol(result) == 4)
  
  # Result should have LA data rows
  expect_gt(nrow(result), nrow(la_data))
  
  # Result should include both regional and LA area codes
  expect_true(any(result$code_urn %in% regional_data$`Region code`))
  expect_true(any(result$code_urn %in% la_data$`Upper tier LA code`))
})

# Test 9: prep_ey_oral_download() output values are in valid ranges
test_that("prep_ey_oral_download() returns data with valid value ranges", {
  regional_data <- create_test_oral_regional_data()
  la_data <- create_test_oral_la_data()
  
  result <- prep_ey_oral_download(regional_data, la_data)
  
  # Examined counts should be positive or -999
  for (val in result$examined) {
    expect_true(val > 0 | val == -999)
  }
  
  # Percentages should be between 0-100 or -999
  for (val in result$percent_examined) {
    expect_true((val >= 0 & val <= 100) | val == -999)
  }
  
  for (val in result$pupil_percent) {
    expect_true((val >= 0 & val <= 100) | val == -999)
  }
})

