# Unit tests for filter_exclusions_suspensions_data()

library(testthat)
library(dplyr)

# Load test dataset
exclsus_data <- readRDS("../test_data/exclusions_test_data.RDS")

test_that("function returns a data.frame with expected number of rows", {
  result <- filter_exclusions_suspensions_data(exclsus_data)

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), N_COUNT)
})

test_that("Values are correct", {
  result <- filter_exclusions_suspensions_data(exclsus_data)

  expect_equal(result[4,3, drop = TRUE], 3)
  expect_equal(result[60,2, drop = TRUE], 3)
  expect_equal(result[31,4, drop = TRUE], 1)
  expect_equal(result[112,3, drop = TRUE], 0)
})

test_that("no NA values remain after processing", {
  result <- filter_exclusions_suspensions_data(exclsus_data)
  expect_false(any(is.na(result)))
})

test_that("education_phase is correctly recoded", {
  result <- filter_exclusions_suspensions_data(exclsus_data)

  expected_phases <- c("primary", "secondary", "special")
  cols <- names(result)

  # Look for columns like primary_total_perm_excl
  expect_true(any(grepl("primary_", cols)))
  expect_true(any(grepl("secondary_", cols)))
})

test_that("characteristic recoding works", {
  result <- filter_exclusions_suspensions_data(exclsus_data)

  # Should contain recoded labels: total, fsm, sen, ehcp
  expect_true(any(grepl("_total_", names(result))))
  expect_true(any(grepl("_fsm_", names(result))))
  expect_true(any(grepl("_sen_", names(result))))
})

test_that("pivot_wider produces expected metric suffixes", {
  result <- filter_exclusions_suspensions_data(exclsus_data)

  expected_suffixes <- c(
    "perm_excl", "perm_excl_rate",
    "suspension", "susp_rate",
    "one_plus_susp", "one_plus_susp_rate"
  )

  for (suffix in expected_suffixes) {
    expect_true(any(endsWith(names(result), suffix)))
  }
})

test_that("NA values are replaced with -999", {
  # Create a modified dataset with a forced NA
  broken <- exclsus_data
  broken$perm_excl[1] <- NA

  result <- filter_exclusions_suspensions_data(broken)

  expect_true(any(result == -999))
})

test_that("error thrown when row count is incorrect", {
  old_N <- N_COUNT
  assign("N_COUNT", 999, envir = .GlobalEnv)

  expect_error(
    filter_exclusions_suspensions_data(exclsus_data),
    "Wrong number of URNs"
  )

  assign("N_COUNT", old_N, envir = .GlobalEnv)
})


