#' Unit test script for the function msoa_statistics() in insights_functions.R
#' 
library(testthat)
library(sf)

dummy_msoa_agg <- readRDS("../test_data/msoa_statistics_test_data.RDS")

dummy_msoa_pop <- readRDS("../test_data/population_data.RDS")


test_that("function returns a data frame with original rows preserved", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), nrow(dummy_msoa_agg))
})

test_that("NAs are removed", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  expect_false(any(is.na(result)))
  
})

test_that("joins correctly match MSOA codes only", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  # No rows lost or duplicated
  expect_equal(result$region_code, dummy_msoa_agg$region_code)
})

test_that("flag columns are added for numeric columns except exclusions", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  expect_true("schools_per_area_flag" %in% names(result))
  expect_true("schools_per_child_flag" %in% names(result))

  # Explicitly excluded columns
  expect_false("centre_lat_flag" %in% names(result))
  expect_false("primary_schools_flag" %in% names(result))
})

test_that("flagging uses 10th and 90th percentiles", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  q <- quantile(result$schools_per_child, probs = c(0.1, 0.9))

  expected <- ifelse(
    result$schools_per_child <= q[1], -1,
    ifelse(result$schools_per_child >= q[2], 1, 0)
  )

  expect_equal(result$schools_per_child_flag, expected)
})

test_that("geometry column is preserved and unchanged", {

  result <- msoa_statistics(dummy_msoa_agg, dummy_msoa_pop)

  expect_true("geometry" %in% names(result))
  expect_equal(result$geometry, dummy_msoa_agg$geometry)
})
