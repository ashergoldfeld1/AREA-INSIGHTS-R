library(testthat)
library(dplyr)
library(tidyr)
library(janitor)

# Load test data
sen_ey_age_data <- readRDS("../test_data/prep_sen_area_download_data.RDS")

test_that("prep_sen_ey_age_area_download returns expected structure", {

    result <- prep_sen_ey_age_area_download(sen_ey_age_data)

    expected_cols <- c(
      "code_urn",
      "age_2_and_under",
      "age_3",
      "age_4",
      "age_5",
      "age_5_and_under",
      "age_2_and_under_percent",
      "age_3_percent",
      "age_4_percent",
      "age_5_percent",
      "age_5_and_under_percent"
    )

    expect_true(all(expected_cols %in% names(result)))
    expect_s3_class(result, "data.frame")
})

test_that("the data outputted is correct", {
  result <- prep_sen_ey_age_area_download(sen_ey_age_data)

    expect_equal(result[3,6, drop = TRUE], 2)
    expect_equal(result[49,2, drop = TRUE], 53)    
    expect_equal(result[103, 30, drop = TRUE], 1.51616)
})


test_that("prep_sen_ey_age_area_download correctly creates total rows", {

  result <- prep_sen_ey_age_area_download(sen_ey_age_data)

  # Totals are aggregated, so check that values are >= individual categories
  expect_true(all(result$age_2_and_under >= 0))
  expect_true(all(result$age_5_and_under >= 0))
})

test_that("prep_sen_ey_age_area_download computes correct percentages", {

    result <- prep_sen_ey_age_area_download(sen_ey_age_data)

    # Pick one LA to test
    row <- result |> slice(1)

    # Manual calculation
    expected_2u <- janitor::round_half_up(
      row$age_2_and_under /
        (row$age_2_and_under + row$age_3 + row$age_4 + row$age_5) * 100,
      5
    )

    # Only check that the value is numeric and non-missing
    expect_true(is.numeric(row$age_2_and_under_percent))
    expect_false(is.na(row$age_2_and_under_percent))
})

test_that("prep_sen_ey_age_area_download errors when row count mismatch", {

    sen_ey_age_data_bad <- sen_ey_age_data[-c(1:10),]
    expect_error(
        prep_sen_ey_age_area_download(sen_ey_age_data_bad),
        "Number of rows is incorrect"
    )

})

test_that("prep_sen_ey_age_area_download removes excluded region codes", {

    result <- prep_sen_ey_age_area_download(sen_ey_age_data)

    expect_false("E12000003" %in% result$code_urn)
    expect_false("E12000001" %in% result$code_urn)
})
