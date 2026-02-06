library(testthat)
library(dplyr)

ehe_data <- readRDS("../test_data/prep_ehe_data.RDS")

# --- Run tests ---
test_that("prep_ehe_data_download returns a dataframe", {
  result <- suppressWarnings(prep_ehe_data_download(ehe_data))
  expect_s3_class(result, "data.frame")
  expect_true(all(c("code_urn", "ehe_total", "ehe_primary", "ehe_secondary",
    "rate_total", "rate_primary", "rate_secondary") == names(result)))
  expect_equal(result[2,2, drop = TRUE], 220)
  expect_equal(result[101,4, drop = TRUE], 330)
  expect_equal(result[45,7, drop = TRUE], 2.55)
})

test_that("Catch missing LA", {
  ehe_data <- filter(ehe_data, new_la_code != "E06000002")
  expect_error(suppressWarnings(prep_ehe_data_download(ehe_data)),
    "Number of URNs wrong, check data")
})

test_that("prep_ehe_data_download returns a dataframe with correct columns", {
  result <- suppressWarnings(prep_ehe_data_download(ehe_data))

  expect_s3_class(result, "data.frame")

  expected_cols <- c(
    "code_urn",
    "ehe_total", "ehe_primary", "ehe_secondary",
    "rate_total", "rate_primary", "rate_secondary"
  )

  expect_true(all(expected_cols %in% names(result)))
})

test_that("Known values match expected output", {
  result <- suppressWarnings(prep_ehe_data_download(ehe_data))

  expect_equal(result[2, 2, drop = TRUE], 220)
  expect_equal(result[101, 4, drop = TRUE], 330)
  expect_equal(result[45, 7, drop = TRUE], 2.55)
})

test_that("Missing LA triggers error", {
  ehe_missing <- filter(ehe_data, new_la_code != "E06000002")

  expect_error(
    suppressWarnings(prep_ehe_data_download(ehe_missing)),
    "Number of URNs wrong, check data"
  )
})

test_that("'low' values in number and rate convert to 0", {
  ehe_low <- ehe_data
  ehe_low$child_count[1] <- "low"
  ehe_low$rate_per_100[1] <- "low"

  result <- suppressWarnings(prep_ehe_data_download(ehe_low))

  expect_true(any(result$ehe_total == 0))
  expect_true(any(result$rate_total == 0))
})

test_that("Non-numeric strings become -999", {
  ehe_bad <- ehe_data
  ehe_bad$child_count[1] <- "nonsense"
  ehe_bad$rate_per_100[1] <- "nonsense"

  result <- suppressWarnings(prep_ehe_data_download(ehe_bad))

  expect_true(any(result$ehe_total == -999))
  expect_true(any(result$rate_total == -999))
})

test_that("Inner and outer London URNs are removed", {
  result <- suppressWarnings(prep_ehe_data_download(ehe_data))

  expect_false("E13000001" %in% result$code_urn)
  expect_false("E13000002" %in% result$code_urn)
})

test_that("Manually added London row exists and is -999", {
  result <- suppressWarnings(prep_ehe_data_download(ehe_data))

  london_row <- result[result$code_urn == "E12000007", ]

  expect_equal(nrow(london_row), 1)
  expect_true(all(london_row[1, -1] == -999))
})