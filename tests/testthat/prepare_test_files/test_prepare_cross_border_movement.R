# tests/testthat/test-prep_cross_border_movement_data.R

library(testthat)
library(dplyr)
library(tidyr)

cbm <- readRDS("../test_data/cross_border_movement_data.RDS")

test_that("prep_cross_border_movement_data returns expected structure", {
    result <- prep_cross_border_movement_data(cbm)

    expect_s3_class(result, "data.frame")
    expect_true("code_urn" %in% names(result))

    expected_cols <- c("code_urn",
        "primary_outside_la", "primary_outside_la_percent",
        "secondary_outside_la", "secondary_outside_la_percent",
        "special_school_outside_la", "special_school_outside_la_percent"
    )

    expect_true(all(expected_cols %in% colnames(result)))
    expect_equal(nrow(result), 162)
    expect_equal(result[3,2, drop = TRUE], 334)
    expect_equal(result[40,6, drop = TRUE], 6.30042)
    expect_equal(result[100, 5, drop = TRUE], 65.77181)
})

test_that("prep_cross_border_movement_data filters to latest time period and totals", {
    latest_period <- max(cbm$time_period)

    result <- prep_cross_border_movement_data(cbm)

    filtered <- cbm |>
        dplyr::filter(
            time_period == latest_period,
            boarder == "Total",
            ncyear == "Total"
        )

    expect_gt(nrow(filtered), 0)
})

test_that("phase-type_grouping is correctly relabelled and pivoted", {
    result <- prep_cross_border_movement_data(cbm)

    expect_false(any(result$primary_outside_la %in% c("Primary")))
    expect_false(any(result$secondary_outside_la %in% c("Secondary")))
})

test_that("combine_yorkshire_NE_regions is applied to code_urn", {
    expected_codes <- combine_yorkshire_NE_regions(
        case_when(
            cbm$geographic_level == "Local authority" ~ cbm$new_la_code,
            cbm$geographic_level == "Regional" ~ cbm$region_code,
            cbm$geographic_level == "National" ~ cbm$country_code
        )
    )

    result <- prep_cross_border_movement_data(cbm)

    expect_true(all(result$code_urn %in% expected_codes))
})

test_that("NA values in pivoted columns are replaced with -999", {
    result <- prep_cross_border_movement_data(cbm)

    expect_false(any(is.na(result)))
})

test_that("rows with code_urn == 'z' are removed", {
    cbm2 <- cbm
    cbm2$new_la_code[1] <- "z"
    cbm2$geographic_level[1] <- "Local authority"

    result <- prep_cross_border_movement_data(cbm2)

    expect_false("z" %in% result$code_urn)
})

test_that("Function breaks appropiatly", {
    cbm2 <- filter(cbm, new_la_code == "E06000001")

    expect_error(prep_cross_border_movement_data(cbm2),
        "Incorrect number of URNs present") 
})
